;; title: farm-sustainability-tracker
;; version: 1.0.0
;; summary: Sustainable farming practices monitoring and carbon credit management
;; description: Manages farm registration, practice verification, carbon credit tracking,
;;              CSA subscriptions, and impact reporting for sustainable agriculture

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-FARM-NOT-FOUND (err u101))
(define-constant ERR-FARM-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PRACTICE (err u103))
(define-constant ERR-SUBSCRIPTION-NOT-FOUND (err u104))
(define-constant ERR-INSUFFICIENT-CREDITS (err u105))
(define-constant ERR-ALREADY-SUBSCRIBED (err u106))
(define-constant ERR-FARM-NOT-VERIFIED (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-RESOURCE-NOT-FOUND (err u109))
(define-constant ERR-SUBSCRIPTION-ACTIVE (err u110))

;; Practice type constants
(define-constant PRACTICE-REGENERATIVE u1)
(define-constant PRACTICE-ORGANIC u2)
(define-constant PRACTICE-NO-TILL u3)
(define-constant PRACTICE-COVER-CROP u4)
(define-constant PRACTICE-ROTATIONAL-GRAZING u5)
(define-constant PRACTICE-COMPOSTING u6)
(define-constant PRACTICE-WATER-CONSERVATION u7)

;; Verification status
(define-constant STATUS-PENDING u0)
(define-constant STATUS-VERIFIED u1)
(define-constant STATUS-REJECTED u2)

;; data vars
(define-data-var farm-counter uint u0)
(define-data-var practice-counter uint u0)
(define-data-var subscription-counter uint u0)
(define-data-var resource-counter uint u0)
(define-data-var carbon-credit-rate uint u100)

;; data maps
(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    name: (string-utf8 100),
    location: (string-utf8 200),
    size-hectares: uint,
    verification-status: uint,
    carbon-credits: uint,
    total-practices: uint,
    subscriber-count: uint,
    registered-at: uint,
    certifications: (string-utf8 300)
  }
)

(define-map farm-practices
  { practice-id: uint }
  {
    farm-id: uint,
    practice-type: uint,
    description: (string-utf8 500),
    carbon-impact: uint,
    verified: bool,
    recorded-at: uint,
    data-hash: (buff 32)
  }
)

(define-map subscriptions
  { subscription-id: uint }
  {
    farm-id: uint,
    subscriber: principal,
    amount: uint,
    frequency: uint,
    start-block: uint,
    end-block: uint,
    active: bool,
    total-paid: uint
  }
)

(define-map carbon-credits
  { farm-id: uint, holder: principal }
  { balance: uint }
)

(define-map educational-resources
  { resource-id: uint }
  {
    title: (string-utf8 100),
    description: (string-utf8 500),
    contributor: principal,
    resource-hash: (buff 32),
    upvotes: uint,
    created-at: uint
  }
)

(define-map farm-verifiers
  { verifier: principal }
  { authorized: bool }
)

(define-map subscriber-farms
  { subscriber: principal, farm-id: uint }
  { subscription-id: uint, active: bool }
)

;; private functions
(define-private (is-farm-owner (farm-id uint) (caller principal))
  (let ((farm (unwrap! (map-get? farms { farm-id: farm-id }) false)))
    (or
      (is-eq caller (get owner farm))
      (is-eq caller CONTRACT-OWNER)
    )
  )
)

(define-private (is-verifier (caller principal))
  (or
    (is-eq caller CONTRACT-OWNER)
    (default-to false (get authorized (map-get? farm-verifiers { verifier: caller })))
  )
)

(define-private (calculate-carbon-credits (practice-type uint) (impact uint))
  (* impact (var-get carbon-credit-rate))
)

;; public functions
(define-public (register-farm
  (name (string-utf8 100))
  (location (string-utf8 200))
  (size-hectares uint)
  (certifications (string-utf8 300))
)
  (let (
    (farm-id (+ (var-get farm-counter) u1))
  )
    (asserts! (> size-hectares u0) ERR-INVALID-AMOUNT)
    
    (map-set farms
      { farm-id: farm-id }
      {
        owner: tx-sender,
        name: name,
        location: location,
        size-hectares: size-hectares,
        verification-status: STATUS-PENDING,
        carbon-credits: u0,
        total-practices: u0,
        subscriber-count: u0,
        registered-at: stacks-block-height,
        certifications: certifications
      }
    )
    
    (var-set farm-counter farm-id)
    (ok farm-id)
  )
)

(define-public (verify-farm (farm-id uint) (approve bool))
  (let (
    (farm (unwrap! (map-get? farms { farm-id: farm-id }) ERR-FARM-NOT-FOUND))
  )
    (asserts! (is-verifier tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set farms
      { farm-id: farm-id }
      (merge farm {
        verification-status: (if approve STATUS-VERIFIED STATUS-REJECTED)
      })
    )
    
    (ok true)
  )
)

(define-public (record-practice
  (farm-id uint)
  (practice-type uint)
  (description (string-utf8 500))
  (carbon-impact uint)
  (data-hash (buff 32))
)
  (let (
    (farm (unwrap! (map-get? farms { farm-id: farm-id }) ERR-FARM-NOT-FOUND))
    (practice-id (+ (var-get practice-counter) u1))
    (credits (calculate-carbon-credits practice-type carbon-impact))
  )
    (asserts! (is-farm-owner farm-id tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get verification-status farm) STATUS-VERIFIED) ERR-FARM-NOT-VERIFIED)
    (asserts! (<= practice-type PRACTICE-WATER-CONSERVATION) ERR-INVALID-PRACTICE)
    
    (map-set farm-practices
      { practice-id: practice-id }
      {
        farm-id: farm-id,
        practice-type: practice-type,
        description: description,
        carbon-impact: carbon-impact,
        verified: false,
        recorded-at: stacks-block-height,
        data-hash: data-hash
      }
    )
    
    (var-set practice-counter practice-id)
    
    (map-set farms
      { farm-id: farm-id }
      (merge farm { total-practices: (+ (get total-practices farm) u1) })
    )
    
    (ok practice-id)
  )
)

(define-public (verify-practice (practice-id uint) (approve bool))
  (let (
    (practice (unwrap! (map-get? farm-practices { practice-id: practice-id }) ERR-INVALID-PRACTICE))
    (farm (unwrap! (map-get? farms { farm-id: (get farm-id practice) }) ERR-FARM-NOT-FOUND))
    (credits (if approve (calculate-carbon-credits (get practice-type practice) (get carbon-impact practice)) u0))
  )
    (asserts! (is-verifier tx-sender) ERR-NOT-AUTHORIZED)
    
    (map-set farm-practices
      { practice-id: practice-id }
      (merge practice { verified: approve })
    )
    
    (if approve
      (begin
        (map-set farms
          { farm-id: (get farm-id practice) }
          (merge farm { carbon-credits: (+ (get carbon-credits farm) credits) })
        )
        (ok credits)
      )
      (ok u0)
    )
  )
)

(define-public (create-subscription
  (farm-id uint)
  (amount uint)
  (frequency uint)
  (duration-blocks uint)
)
  (let (
    (farm (unwrap! (map-get? farms { farm-id: farm-id }) ERR-FARM-NOT-FOUND))
    (subscription-id (+ (var-get subscription-counter) u1))
    (existing (map-get? subscriber-farms { subscriber: tx-sender, farm-id: farm-id }))
  )
    (asserts! (is-eq (get verification-status farm) STATUS-VERIFIED) ERR-FARM-NOT-VERIFIED)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    (asserts! (is-none existing) ERR-ALREADY-SUBSCRIBED)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      {
        farm-id: farm-id,
        subscriber: tx-sender,
        amount: amount,
        frequency: frequency,
        start-block: stacks-block-height,
        end-block: (+ stacks-block-height duration-blocks),
        active: true,
        total-paid: u0
      }
    )
    
    (map-set subscriber-farms
      { subscriber: tx-sender, farm-id: farm-id }
      { subscription-id: subscription-id, active: true }
    )
    
    (map-set farms
      { farm-id: farm-id }
      (merge farm { subscriber-count: (+ (get subscriber-count farm) u1) })
    )
    
    (var-set subscription-counter subscription-id)
    (ok subscription-id)
  )
)

(define-public (cancel-subscription (subscription-id uint))
  (let (
    (subscription (unwrap! (map-get? subscriptions { subscription-id: subscription-id }) ERR-SUBSCRIPTION-NOT-FOUND))
    (farm (unwrap! (map-get? farms { farm-id: (get farm-id subscription) }) ERR-FARM-NOT-FOUND))
  )
    (asserts! (is-eq tx-sender (get subscriber subscription)) ERR-NOT-AUTHORIZED)
    (asserts! (get active subscription) ERR-SUBSCRIPTION-ACTIVE)
    
    (map-set subscriptions
      { subscription-id: subscription-id }
      (merge subscription { active: false })
    )
    
    (map-set subscriber-farms
      { subscriber: tx-sender, farm-id: (get farm-id subscription) }
      { subscription-id: subscription-id, active: false }
    )
    
    (map-set farms
      { farm-id: (get farm-id subscription) }
      (merge farm { subscriber-count: (- (get subscriber-count farm) u1) })
    )
    
    (ok true)
  )
)

(define-public (transfer-carbon-credits (farm-id uint) (recipient principal) (amount uint))
  (let (
    (farm (unwrap! (map-get? farms { farm-id: farm-id }) ERR-FARM-NOT-FOUND))
    (sender-credits (default-to { balance: u0 } (map-get? carbon-credits { farm-id: farm-id, holder: tx-sender })))
  )
    (asserts! (>= (get balance sender-credits) amount) ERR-INSUFFICIENT-CREDITS)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    (map-set carbon-credits
      { farm-id: farm-id, holder: tx-sender }
      { balance: (- (get balance sender-credits) amount) }
    )
    
    (let (
      (recipient-credits (default-to { balance: u0 } (map-get? carbon-credits { farm-id: farm-id, holder: recipient })))
    )
      (map-set carbon-credits
        { farm-id: farm-id, holder: recipient }
        { balance: (+ (get balance recipient-credits) amount) }
      )
    )
    
    (ok true)
  )
)

(define-public (add-educational-resource
  (title (string-utf8 100))
  (description (string-utf8 500))
  (resource-hash (buff 32))
)
  (let (
    (resource-id (+ (var-get resource-counter) u1))
  )
    (map-set educational-resources
      { resource-id: resource-id }
      {
        title: title,
        description: description,
        contributor: tx-sender,
        resource-hash: resource-hash,
        upvotes: u0,
        created-at: stacks-block-height
      }
    )
    
    (var-set resource-counter resource-id)
    (ok resource-id)
  )
)

(define-public (upvote-resource (resource-id uint))
  (let (
    (resource (unwrap! (map-get? educational-resources { resource-id: resource-id }) ERR-RESOURCE-NOT-FOUND))
  )
    (map-set educational-resources
      { resource-id: resource-id }
      (merge resource { upvotes: (+ (get upvotes resource) u1) })
    )
    
    (ok true)
  )
)

(define-public (add-verifier (new-verifier principal))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    
    (map-set farm-verifiers
      { verifier: new-verifier }
      { authorized: true }
    )
    
    (ok true)
  )
)

(define-public (update-carbon-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
    (asserts! (> new-rate u0) ERR-INVALID-AMOUNT)
    
    (var-set carbon-credit-rate new-rate)
    (ok true)
  )
)

;; read only functions
(define-read-only (get-farm (farm-id uint))
  (ok (map-get? farms { farm-id: farm-id }))
)

(define-read-only (get-practice (practice-id uint))
  (ok (map-get? farm-practices { practice-id: practice-id }))
)

(define-read-only (get-subscription (subscription-id uint))
  (ok (map-get? subscriptions { subscription-id: subscription-id }))
)

(define-read-only (get-carbon-credits (farm-id uint) (holder principal))
  (ok (default-to { balance: u0 } (map-get? carbon-credits { farm-id: farm-id, holder: holder })))
)

(define-read-only (get-resource (resource-id uint))
  (ok (map-get? educational-resources { resource-id: resource-id }))
)

(define-read-only (get-farm-count)
  (ok (var-get farm-counter))
)

(define-read-only (get-practice-count)
  (ok (var-get practice-counter))
)

(define-read-only (get-subscription-count)
  (ok (var-get subscription-counter))
)

(define-read-only (get-resource-count)
  (ok (var-get resource-counter))
)

(define-read-only (is-subscriber (subscriber principal) (farm-id uint))
  (match (map-get? subscriber-farms { subscriber: subscriber, farm-id: farm-id })
    record (ok (get active record))
    (ok false)
  )
)

(define-read-only (check-verifier-status (verifier principal))
  (ok (is-verifier verifier))
)

