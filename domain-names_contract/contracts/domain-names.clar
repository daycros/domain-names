
;; title: domain-names
;; version: 1.0.0
;; summary: IP registry smart contract for domain name ownership and trademark conflict resolution
;; description: This contract manages domain name registrations, ownership transfers, and trademark dispute resolution

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-domain-not-found (err u102))
(define-constant err-domain-already-exists (err u103))
(define-constant err-invalid-domain-name (err u104))
(define-constant err-trademark-conflict (err u105))
(define-constant err-dispute-not-found (err u106))
(define-constant err-dispute-already-resolved (err u107))
(define-constant err-insufficient-payment (err u108))

;; Minimum registration cost (in microSTX)
(define-constant min-registration-cost u1000000) ;; 1 STX

;; Maximum domain name length
(define-constant max-domain-length u63)

;; data vars
;;
(define-data-var next-dispute-id uint u1)

;; data maps
;;
;; Domain registry: domain-name -> owner info
(define-map domain-registry
  { domain: (string-ascii 63) }
  {
    owner: principal,
    registered-at: uint,
    expires-at: uint,
    trademark-status: (string-ascii 20) ;; "none", "pending", "approved", "disputed"
  }
)

;; Trademark registry: trademark -> owner info
(define-map trademark-registry
  { trademark: (string-ascii 63) }
  {
    owner: principal,
    registered-at: uint,
    domains: (list 10 (string-ascii 63))
  }
)

;; Dispute registry: dispute-id -> dispute info
(define-map dispute-registry
  { dispute-id: uint }
  {
    complainant: principal,
    defendant: principal,
    domain: (string-ascii 63),
    trademark: (string-ascii 63),
    status: (string-ascii 20), ;; "pending", "resolved-for-complainant", "resolved-for-defendant"
    created-at: uint,
    resolved-at: (optional uint)
  }
)

;; public functions
;;

;; Register a new domain
(define-public (register-domain (domain (string-ascii 63)) (years uint))
  (let
    (
      (domain-info (map-get? domain-registry { domain: domain }))
      (registration-cost (* min-registration-cost years))
      (expiry-blocks (* years u52560)) ;; Approximately 1 year in blocks (assuming 10 min blocks)
      (current-block block-height)
    )
    (asserts! (is-none domain-info) err-domain-already-exists)
    (asserts! (> (len domain) u0) err-invalid-domain-name)
    (asserts! (<= (len domain) max-domain-length) err-invalid-domain-name)
    (asserts! (> years u0) err-invalid-domain-name)

    ;; Store domain registration
    (map-set domain-registry
      { domain: domain }
      {
        owner: tx-sender,
        registered-at: current-block,
        expires-at: (+ current-block expiry-blocks),
        trademark-status: "none"
      }
    )

    (ok true)
  )
)

;; Renew domain registration
(define-public (renew-domain (domain (string-ascii 63)) (years uint))
  (let
    (
      (domain-info (unwrap! (map-get? domain-registry { domain: domain }) err-domain-not-found))
      (renewal-cost (* min-registration-cost years))
      (extension-blocks (* years u52560))
    )
    (asserts! (is-eq (get owner domain-info) tx-sender) err-not-authorized)
    (asserts! (> years u0) err-invalid-domain-name)

    ;; Update domain expiry
    (map-set domain-registry
      { domain: domain }
      (merge domain-info { expires-at: (+ (get expires-at domain-info) extension-blocks) })
    )

    (ok true)
  )
)

;; Transfer domain ownership
(define-public (transfer-domain (domain (string-ascii 63)) (new-owner principal))
  (let
    (
      (domain-info (unwrap! (map-get? domain-registry { domain: domain }) err-domain-not-found))
    )
    (asserts! (is-eq (get owner domain-info) tx-sender) err-not-authorized)
    (asserts! (> (get expires-at domain-info) block-height) err-domain-not-found)

    ;; Update domain owner
    (map-set domain-registry
      { domain: domain }
      (merge domain-info { owner: new-owner })
    )

    (ok true)
  )
)

;; Register a trademark
(define-public (register-trademark (trademark (string-ascii 63)))
  (let
    (
      (trademark-info (map-get? trademark-registry { trademark: trademark }))
    )
    (asserts! (is-none trademark-info) err-domain-already-exists)
    (asserts! (> (len trademark) u0) err-invalid-domain-name)
    (asserts! (<= (len trademark) max-domain-length) err-invalid-domain-name)

    ;; Store trademark registration
    (map-set trademark-registry
      { trademark: trademark }
      {
        owner: tx-sender,
        registered-at: block-height,
        domains: (list)
      }
    )

    (ok true)
  )
)

;; File a trademark dispute
(define-public (file-dispute (domain (string-ascii 63)) (trademark (string-ascii 63)))
  (let
    (
      (domain-info (unwrap! (map-get? domain-registry { domain: domain }) err-domain-not-found))
      (trademark-info (unwrap! (map-get? trademark-registry { trademark: trademark }) err-domain-not-found))
      (dispute-id (var-get next-dispute-id))
    )
    (asserts! (is-eq (get owner trademark-info) tx-sender) err-not-authorized)
    (asserts! (not (is-eq (get owner domain-info) tx-sender)) err-not-authorized)

    ;; Create dispute record
    (map-set dispute-registry
      { dispute-id: dispute-id }
      {
        complainant: tx-sender,
        defendant: (get owner domain-info),
        domain: domain,
        trademark: trademark,
        status: "pending",
        created-at: block-height,
        resolved-at: none
      }
    )

    ;; Update domain trademark status
    (map-set domain-registry
      { domain: domain }
      (merge domain-info { trademark-status: "disputed" })
    )

    ;; Increment dispute ID
    (var-set next-dispute-id (+ dispute-id u1))

    (ok dispute-id)
  )
)

;; Resolve dispute (only contract owner)
(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 20)))
  (let
    (
      (dispute-info (unwrap! (map-get? dispute-registry { dispute-id: dispute-id }) err-dispute-not-found))
      (domain-info (unwrap! (map-get? domain-registry { domain: (get domain dispute-info) }) err-domain-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status dispute-info) "pending") err-dispute-already-resolved)

    ;; Update dispute status
    (map-set dispute-registry
      { dispute-id: dispute-id }
      (merge dispute-info
        {
          status: resolution,
          resolved-at: (some block-height)
        })
    )

    ;; If resolved for complainant, transfer domain
    (if (is-eq resolution "resolved-for-complainant")
      (map-set domain-registry
        { domain: (get domain dispute-info) }
        (merge domain-info
          {
            owner: (get complainant dispute-info),
            trademark-status: "approved"
          })
      )
      ;; If resolved for defendant, clear dispute status
      (map-set domain-registry
        { domain: (get domain dispute-info) }
        (merge domain-info { trademark-status: "none" })
      )
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get domain information
(define-read-only (get-domain-info (domain (string-ascii 63)))
  (map-get? domain-registry { domain: domain })
)

;; Get trademark information
(define-read-only (get-trademark-info (trademark (string-ascii 63)))
  (map-get? trademark-registry { trademark: trademark })
)

;; Get dispute information
(define-read-only (get-dispute-info (dispute-id uint))
  (map-get? dispute-registry { dispute-id: dispute-id })
)

;; Check if domain is available
(define-read-only (is-domain-available (domain (string-ascii 63)))
  (match (map-get? domain-registry { domain: domain })
    domain-data (< (get expires-at domain-data) block-height)
    true
  )
)

;; Get domain owner
(define-read-only (get-domain-owner (domain (string-ascii 63)))
  (match (map-get? domain-registry { domain: domain })
    domain-data
      (if (> (get expires-at domain-data) block-height)
        (some (get owner domain-data))
        none
      )
    none
  )
)

;; Check if caller owns domain
(define-read-only (caller-owns-domain (domain (string-ascii 63)))
  (match (get-domain-owner domain)
    owner (is-eq owner tx-sender)
    false
  )
)

;; Get next dispute ID
(define-read-only (get-next-dispute-id)
  (var-get next-dispute-id)
)

;; private functions
;;

;; Validate domain name format (basic validation)
(define-private (is-valid-domain-name (domain (string-ascii 63)))
  (and
    (> (len domain) u0)
    (<= (len domain) max-domain-length)
  )
)
