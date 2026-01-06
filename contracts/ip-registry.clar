;; IP Registry - Blockchain Intellectual Property Timestamping System
;; This contract allows creators to register and timestamp intellectual property
;; with cryptographic proof of originality and ownership.

;; Constants
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_ALREADY_EXISTS (err u102))
(define-constant ERR_INVALID_CATEGORY (err u103))
(define-constant ERR_ALREADY_REVOKED (err u104))
(define-constant ERR_INVALID_INPUT (err u105))
(define-constant ERR_DUPLICATE_HASH (err u106))
(define-constant ERR_NOT_COLLABORATOR (err u107))

;; Category constants
(define-constant CATEGORY_PATENT u1)
(define-constant CATEGORY_COPYRIGHT u2)
(define-constant CATEGORY_TRADEMARK u3)
(define-constant CATEGORY_TRADE_SECRET u4)
(define-constant CATEGORY_DESIGN u5)

;; Data Variables
(define-data-var registration-nonce uint u0)
(define-data-var total-registrations uint u0)

;; Data Maps
(define-map registrations
  uint
  {
    creator: principal,
    owner: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    content-hash: (buff 64),
    category: uint,
    registration-height: uint,
    last-updated-height: uint,
    is-revoked: bool
  }
)

(define-map content-hash-registry
  (buff 64)
  uint
)

(define-map creator-registrations
  { creator: principal, index: uint }
  uint
)

(define-map creator-registration-count
  principal
  uint
)

(define-map collaborators
  { registration-id: uint, collaborator: principal }
  bool
)

(define-map collaborator-count
  uint
  uint
)

(define-map licenses
  uint
  {
    license-type: (string-utf8 128),
    terms: (string-utf8 1024),
    set-at-height: uint
  }
)

;; Private Functions

(define-private (is-valid-category (category uint))
  (or
    (is-eq category CATEGORY_PATENT)
    (or
      (is-eq category CATEGORY_COPYRIGHT)
      (or
        (is-eq category CATEGORY_TRADEMARK)
        (or
          (is-eq category CATEGORY_TRADE_SECRET)
          (is-eq category CATEGORY_DESIGN)
        )
      )
    )
  )
)

(define-private (increment-nonce)
  (let ((current-nonce (var-get registration-nonce)))
    (var-set registration-nonce (+ current-nonce u1))
    current-nonce
  )
)

(define-private (increment-total)
  (let ((current-total (var-get total-registrations)))
    (var-set total-registrations (+ current-total u1))
    current-total
  )
)

(define-private (get-creator-index (creator principal))
  (default-to u0 (map-get? creator-registration-count creator))
)

(define-private (increment-creator-index (creator principal))
  (let ((current-index (get-creator-index creator)))
    (map-set creator-registration-count creator (+ current-index u1))
    current-index
  )
)

;; Public Functions

(define-public (register-ip 
  (category uint)
  (title (string-utf8 256))
  (description (string-utf8 1024))
  (content-hash (buff 64))
)
  (let
    (
      (registration-id (+ (var-get registration-nonce) u1))
      (creator-index (get-creator-index tx-sender))
    )
    (asserts! (is-valid-category category) ERR_INVALID_CATEGORY)
    (asserts! (> (len title) u0) ERR_INVALID_INPUT)
    (asserts! (> (len description) u0) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? content-hash-registry content-hash)) ERR_DUPLICATE_HASH)
    
    (map-set registrations
      registration-id
      {
        creator: tx-sender,
        owner: tx-sender,
        title: title,
        description: description,
        content-hash: content-hash,
        category: category,
        registration-height: stacks-block-height,
        last-updated-height: stacks-block-height,
        is-revoked: false
      }
    )
    
    (map-set content-hash-registry content-hash registration-id)
    (map-set creator-registrations { creator: tx-sender, index: creator-index } registration-id)
    (increment-creator-index tx-sender)
    (increment-nonce)
    (increment-total)
    
    (ok registration-id)
  )
)

(define-public (transfer-ownership (registration-id uint) (new-owner principal))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq (get owner registration) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-revoked registration)) ERR_ALREADY_REVOKED)
    
    (map-set registrations
      registration-id
      (merge registration {
        owner: new-owner,
        last-updated-height: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (update-metadata 
  (registration-id uint)
  (new-title (string-utf8 256))
  (new-description (string-utf8 1024))
  (new-category uint)
)
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq (get owner registration) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-revoked registration)) ERR_ALREADY_REVOKED)
    (asserts! (is-valid-category new-category) ERR_INVALID_CATEGORY)
    (asserts! (> (len new-title) u0) ERR_INVALID_INPUT)
    (asserts! (> (len new-description) u0) ERR_INVALID_INPUT)
    
    (map-set registrations
      registration-id
      (merge registration {
        title: new-title,
        description: new-description,
        category: new-category,
        last-updated-height: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (revoke-registration (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq (get owner registration) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-revoked registration)) ERR_ALREADY_REVOKED)
    
    (map-set registrations
      registration-id
      (merge registration {
        is-revoked: true,
        last-updated-height: stacks-block-height
      })
    )
    
    (ok true)
  )
)

(define-public (add-collaborator (registration-id uint) (collaborator principal))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
      (current-count (default-to u0 (map-get? collaborator-count registration-id)))
    )
    (asserts! (is-eq (get owner registration) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-revoked registration)) ERR_ALREADY_REVOKED)
    (asserts! (is-none (map-get? collaborators { registration-id: registration-id, collaborator: collaborator })) ERR_ALREADY_EXISTS)
    
    (map-set collaborators
      { registration-id: registration-id, collaborator: collaborator }
      true
    )
    
    (map-set collaborator-count registration-id (+ current-count u1))
    
    (ok true)
  )
)

(define-public (remove-collaborator (registration-id uint) (collaborator principal))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
      (current-count (default-to u0 (map-get? collaborator-count registration-id)))
    )
    (asserts! (is-eq (get owner registration) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-revoked registration)) ERR_ALREADY_REVOKED)
    (asserts! (is-some (map-get? collaborators { registration-id: registration-id, collaborator: collaborator })) ERR_NOT_COLLABORATOR)
    
    (map-delete collaborators { registration-id: registration-id, collaborator: collaborator })
    
    (map-set collaborator-count registration-id (- current-count u1))
    
    (ok true)
  )
)

(define-public (set-license 
  (registration-id uint)
  (license-type (string-utf8 128))
  (terms (string-utf8 1024))
)
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (asserts! (is-eq (get owner registration) tx-sender) ERR_UNAUTHORIZED)
    (asserts! (not (get is-revoked registration)) ERR_ALREADY_REVOKED)
    (asserts! (> (len license-type) u0) ERR_INVALID_INPUT)
    (asserts! (> (len terms) u0) ERR_INVALID_INPUT)
    
    (map-set licenses
      registration-id
      {
        license-type: license-type,
        terms: terms,
        set-at-height: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-registration (registration-id uint))
  (ok (map-get? registrations registration-id))
)

(define-read-only (get-registration-by-creator (creator principal) (index uint))
  (let
    (
      (registration-id (map-get? creator-registrations { creator: creator, index: index }))
    )
    (ok registration-id)
  )
)

(define-read-only (get-creator-registration-count (creator principal))
  (ok (default-to u0 (map-get? creator-registration-count creator)))
)

(define-read-only (check-content-hash (content-hash (buff 64)))
  (ok (map-get? content-hash-registry content-hash))
)

(define-read-only (get-total-registrations)
  (ok (var-get total-registrations))
)

(define-read-only (verify-ownership (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (ok (get owner registration))
  )
)

(define-read-only (is-collaborator (registration-id uint) (collaborator principal))
  (ok (default-to false (map-get? collaborators { registration-id: registration-id, collaborator: collaborator })))
)

(define-read-only (get-collaborator-count (registration-id uint))
  (ok (default-to u0 (map-get? collaborator-count registration-id)))
)

(define-read-only (get-license (registration-id uint))
  (ok (map-get? licenses registration-id))
)

(define-read-only (is-registration-revoked (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (ok (get is-revoked registration))
  )
)

(define-read-only (get-registration-height (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (ok (get registration-height registration))
  )
)

(define-read-only (get-creator (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (ok (get creator registration))
  )
)

(define-read-only (get-category-name (category uint))
  (ok
    (if (is-eq category CATEGORY_PATENT)
      "Patent"
      (if (is-eq category CATEGORY_COPYRIGHT)
        "Copyright"
        (if (is-eq category CATEGORY_TRADEMARK)
          "Trademark"
          (if (is-eq category CATEGORY_TRADE_SECRET)
            "Trade Secret"
            (if (is-eq category CATEGORY_DESIGN)
              "Design"
              "Unknown"
            )
          )
        )
      )
    )
  )
)

(define-read-only (get-content-hash (registration-id uint))
  (let
    (
      (registration (unwrap! (map-get? registrations registration-id) ERR_NOT_FOUND))
    )
    (ok (get content-hash registration))
  )
)

;; title: ip-registry
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

