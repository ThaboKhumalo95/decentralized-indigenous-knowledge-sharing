;; Indigenous Knowledge Preservator Smart Contract
;; Manages traditional knowledge documentation and cultural preservation

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u103))

;; Data Variables
(define-data-var knowledge-id-nonce uint u0)
(define-data-var community-id-nonce uint u0)
(define-data-var practitioner-id-nonce uint u0)

;; Data Maps

;; Traditional knowledge records
(define-map knowledge-records
    { knowledge-id: uint }
    {
        title: (string-ascii 200),
        knowledge-type: (string-ascii 100),
        description: (string-ascii 500),
        community-id: uint,
        practitioner-id: uint,
        access-level: (string-ascii 50),
        documented-at: uint,
        verified: bool
    }
)

;; Indigenous communities
(define-map communities
    { community-id: uint }
    {
        community-name: (string-ascii 200),
        location: (string-ascii 200),
        contact-principal: principal,
        member-count: uint,
        knowledge-count: uint,
        registered-at: uint
    }
)

;; Knowledge practitioners
(define-map practitioners
    { practitioner-id: uint }
    {
        practitioner-address: principal,
        community-id: uint,
        specialization: (string-ascii 200),
        knowledge-contributed: uint,
        verified: bool,
        joined-at: uint
    }
)

;; Practitioner lookup
(define-map practitioner-address-to-id
    { practitioner-address: principal }
    { practitioner-id: uint }
)

;; Educational programs
(define-map education-programs
    { program-id: uint }
    {
        program-name: (string-ascii 200),
        community-id: uint,
        participants: uint,
        active: bool
    }
)

;; Cultural protocols
(define-map cultural-protocols
    { community-id: uint }
    {
        protocols: (string-ascii 500),
        last-updated: uint
    }
)

;; Read-only functions

(define-read-only (get-knowledge (knowledge-id uint))
    (map-get? knowledge-records { knowledge-id: knowledge-id })
)

(define-read-only (get-community (community-id uint))
    (map-get? communities { community-id: community-id })
)

(define-read-only (get-practitioner (practitioner-id uint))
    (map-get? practitioners { practitioner-id: practitioner-id })
)

(define-read-only (get-practitioner-by-address (practitioner-address principal))
    (match (map-get? practitioner-address-to-id { practitioner-address: practitioner-address })
        entry (map-get? practitioners { practitioner-id: (get practitioner-id entry) })
        none
    )
)

(define-read-only (get-cultural-protocols (community-id uint))
    (map-get? cultural-protocols { community-id: community-id })
)

;; Public functions

;; Register indigenous community
(define-public (register-community
    (community-name (string-ascii 200))
    (location (string-ascii 200))
    (member-count uint))
    (let
        (
            (new-community-id (+ (var-get community-id-nonce) u1))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set communities
            { community-id: new-community-id }
            {
                community-name: community-name,
                location: location,
                contact-principal: tx-sender,
                member-count: member-count,
                knowledge-count: u0,
                registered-at: stacks-block-height
            }
        )
        
        (var-set community-id-nonce new-community-id)
        (ok new-community-id)
    )
)

;; Register practitioner
(define-public (register-practitioner
    (community-id uint)
    (specialization (string-ascii 200)))
    (let
        (
            (new-practitioner-id (+ (var-get practitioner-id-nonce) u1))
            (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
        )
        (map-set practitioners
            { practitioner-id: new-practitioner-id }
            {
                practitioner-address: tx-sender,
                community-id: community-id,
                specialization: specialization,
                knowledge-contributed: u0,
                verified: false,
                joined-at: stacks-block-height
            }
        )
        
        (map-set practitioner-address-to-id
            { practitioner-address: tx-sender }
            { practitioner-id: new-practitioner-id }
        )
        
        (var-set practitioner-id-nonce new-practitioner-id)
        (ok new-practitioner-id)
    )
)

;; Document traditional knowledge
(define-public (document-knowledge
    (title (string-ascii 200))
    (knowledge-type (string-ascii 100))
    (description (string-ascii 500))
    (access-level (string-ascii 50)))
    (let
        (
            (new-knowledge-id (+ (var-get knowledge-id-nonce) u1))
            (practitioner-entry (unwrap! (map-get? practitioner-address-to-id { practitioner-address: tx-sender }) err-not-found))
            (practitioner (unwrap! (map-get? practitioners { practitioner-id: (get practitioner-id practitioner-entry) }) err-not-found))
        )
        (map-set knowledge-records
            { knowledge-id: new-knowledge-id }
            {
                title: title,
                knowledge-type: knowledge-type,
                description: description,
                community-id: (get community-id practitioner),
                practitioner-id: (get practitioner-id practitioner-entry),
                access-level: access-level,
                documented-at: stacks-block-height,
                verified: false
            }
        )
        
        (var-set knowledge-id-nonce new-knowledge-id)
        (ok new-knowledge-id)
    )
)

;; Verify knowledge record
(define-public (verify-knowledge (knowledge-id uint))
    (let
        (
            (knowledge (unwrap! (map-get? knowledge-records { knowledge-id: knowledge-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        
        (map-set knowledge-records
            { knowledge-id: knowledge-id }
            (merge knowledge { verified: true })
        )
        (ok true)
    )
)

;; Set cultural protocols
(define-public (set-cultural-protocols
    (community-id uint)
    (protocols (string-ascii 500)))
    (let
        (
            (community (unwrap! (map-get? communities { community-id: community-id }) err-not-found))
        )
        (asserts! (is-eq tx-sender (get contact-principal community)) err-unauthorized)
        
        (map-set cultural-protocols
            { community-id: community-id }
            {
                protocols: protocols,
                last-updated: stacks-block-height
            }
        )
        (ok true)
    )
)
