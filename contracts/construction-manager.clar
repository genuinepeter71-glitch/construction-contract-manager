;; Construction Contract Management System
;; Tracks materials, construction stages, payments, and prevents fraud through blockchain verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-status (err u104))
(define-constant err-insufficient-funds (err u105))
(define-constant err-stage-not-complete (err u106))
(define-constant err-invalid-amount (err u107))
(define-constant err-payment-locked (err u108))
(define-constant err-already-verified (err u109))
(define-constant err-material-shortage (err u110))
(define-constant err-invalid-stage (err u111))
(define-constant err-duplicate-material (err u112))

;; Data Variables
(define-data-var contract-counter uint u0)
(define-data-var material-counter uint u0)
(define-data-var payment-counter uint u0)
(define-data-var stage-counter uint u0)

;; Construction Contract Status
(define-map construction-contracts
  uint
  {
    contractor: principal,
    client: principal,
    project-name: (string-ascii 100),
    total-budget: uint,
    remaining-budget: uint,
    start-block: uint,
    deadline-block: uint,
    current-stage: uint,
    total-stages: uint,
    is-active: bool,
    is-completed: bool,
    created-at: uint
  }
)

;; Construction Stages
(define-map construction-stages
  { contract-id: uint, stage-id: uint }
  {
    stage-name: (string-ascii 50),
    description: (string-ascii 200),
    allocated-budget: uint,
    spent-amount: uint,
    start-block: uint,
    completion-block: uint,
    is-verified: bool,
    is-completed: bool,
    verifier: (optional principal)
  }
)

;; Material Tracking
(define-map materials
  uint
  {
    contract-id: uint,
    stage-id: uint,
    material-name: (string-ascii 50),
    quantity: uint,
    unit-price: uint,
    total-cost: uint,
    supplier: principal,
    delivery-block: uint,
    is-delivered: bool,
    is-verified: bool,
    quality-rating: uint
  }
)

;; Payment Records
(define-map payments
  uint
  {
    contract-id: uint,
    stage-id: uint,
    payer: principal,
    recipient: principal,
    amount: uint,
    payment-type: (string-ascii 30),
    block-height: uint,
    is-released: bool,
    is-disputed: bool,
    notes: (string-ascii 150)
  }
)

;; Contract Participants (for authorization)
(define-map contract-participants
  { contract-id: uint, participant: principal }
  {
    role: (string-ascii 20),
    can-verify: bool,
    can-approve-payments: bool,
    added-at: uint
  }
)

;; Material Inventory per Contract
(define-map material-inventory
  { contract-id: uint, material-name: (string-ascii 50) }
  {
    total-quantity: uint,
    used-quantity: uint,
    available-quantity: uint
  }
)

;; Read-only functions

(define-read-only (get-contract-details (contract-id uint))
  (ok (map-get? construction-contracts contract-id))
)

(define-read-only (get-stage-details (contract-id uint) (stage-id uint))
  (ok (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id }))
)

(define-read-only (get-material-details (material-id uint))
  (ok (map-get? materials material-id))
)

(define-read-only (get-payment-details (payment-id uint))
  (ok (map-get? payments payment-id))
)

(define-read-only (get-participant-role (contract-id uint) (participant principal))
  (ok (map-get? contract-participants { contract-id: contract-id, participant: participant }))
)

(define-read-only (get-material-inventory (contract-id uint) (material-name (string-ascii 50)))
  (ok (map-get? material-inventory { contract-id: contract-id, material-name: material-name }))
)

(define-read-only (get-contract-counter)
  (ok (var-get contract-counter))
)

(define-read-only (get-material-counter)
  (ok (var-get material-counter))
)

(define-read-only (get-payment-counter)
  (ok (var-get payment-counter))
)

(define-read-only (calculate-stage-completion-percentage (contract-id uint) (stage-id uint))
  (let
    (
      (stage (unwrap! (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id }) (err err-not-found)))
      (allocated (get allocated-budget stage))
      (spent (get spent-amount stage))
    )
    (if (> allocated u0)
      (ok (/ (* spent u100) allocated))
      (ok u0)
    )
  )
)

(define-read-only (calculate-total-budget-spent (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
      (total (get total-budget contract-data))
      (remaining (get remaining-budget contract-data))
    )
    (ok (- total remaining))
  )
)

;; Private functions

(define-private (is-contract-participant (contract-id uint) (participant principal))
  (is-some (map-get? contract-participants { contract-id: contract-id, participant: participant }))
)

(define-private (can-verify-stage (contract-id uint) (participant principal))
  (match (map-get? contract-participants { contract-id: contract-id, participant: participant })
    participant-data (get can-verify participant-data)
    false
  )
)

(define-private (can-approve-payment (contract-id uint) (participant principal))
  (match (map-get? contract-participants { contract-id: contract-id, participant: participant })
    participant-data (get can-approve-payments participant-data)
    false
  )
)

;; Public functions

;; Create a new construction contract
(define-public (create-construction-contract 
  (contractor principal)
  (client principal)
  (project-name (string-ascii 100))
  (total-budget uint)
  (deadline-blocks uint)
  (total-stages uint))
  (let
    (
      (new-id (+ (var-get contract-counter) u1))
      (current-block stacks-block-height)
    )
    (asserts! (> total-budget u0) (err err-invalid-amount))
    (asserts! (> total-stages u0) (err err-invalid-stage))
    
    (map-set construction-contracts new-id
      {
        contractor: contractor,
        client: client,
        project-name: project-name,
        total-budget: total-budget,
        remaining-budget: total-budget,
        start-block: current-block,
        deadline-block: (+ current-block deadline-blocks),
        current-stage: u0,
        total-stages: total-stages,
        is-active: true,
        is-completed: false,
        created-at: current-block
      }
    )
    
    ;; Add contractor as participant
    (map-set contract-participants 
      { contract-id: new-id, participant: contractor }
      {
        role: "contractor",
        can-verify: false,
        can-approve-payments: false,
        added-at: current-block
      }
    )
    
    ;; Add client as participant
    (map-set contract-participants 
      { contract-id: new-id, participant: client }
      {
        role: "client",
        can-verify: true,
        can-approve-payments: true,
        added-at: current-block
      }
    )
    
    (var-set contract-counter new-id)
    (ok new-id)
  )
)

;; Add a construction stage
(define-public (add-construction-stage
  (contract-id uint)
  (stage-id uint)
  (stage-name (string-ascii 50))
  (description (string-ascii 200))
  (allocated-budget uint))
  (let
    (
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
    )
    (asserts! (is-contract-participant contract-id tx-sender) (err err-unauthorized))
    (asserts! (get is-active contract-data) (err err-invalid-status))
    (asserts! (<= stage-id (get total-stages contract-data)) (err err-invalid-stage))
    (asserts! (is-none (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id })) (err err-already-exists))
    
    (map-set construction-stages 
      { contract-id: contract-id, stage-id: stage-id }
      {
        stage-name: stage-name,
        description: description,
        allocated-budget: allocated-budget,
        spent-amount: u0,
        start-block: stacks-block-height,
        completion-block: u0,
        is-verified: false,
        is-completed: false,
        verifier: none
      }
    )
    
    (ok true)
  )
)

;; Register material delivery
(define-public (register-material
  (contract-id uint)
  (stage-id uint)
  (material-name (string-ascii 50))
  (quantity uint)
  (unit-price uint)
  (supplier principal))
  (let
    (
      (new-material-id (+ (var-get material-counter) u1))
      (total-cost (* quantity unit-price))
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
      (stage-data (unwrap! (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id }) (err err-not-found)))
      (current-inventory (default-to 
        { total-quantity: u0, used-quantity: u0, available-quantity: u0 }
        (map-get? material-inventory { contract-id: contract-id, material-name: material-name })
      ))
    )
    (asserts! (is-contract-participant contract-id tx-sender) (err err-unauthorized))
    (asserts! (get is-active contract-data) (err err-invalid-status))
    (asserts! (> quantity u0) (err err-invalid-amount))
    
    ;; Register material
    (map-set materials new-material-id
      {
        contract-id: contract-id,
        stage-id: stage-id,
        material-name: material-name,
        quantity: quantity,
        unit-price: unit-price,
        total-cost: total-cost,
        supplier: supplier,
        delivery-block: stacks-block-height,
        is-delivered: true,
        is-verified: false,
        quality-rating: u0
      }
    )
    
    ;; Update inventory
    (map-set material-inventory
      { contract-id: contract-id, material-name: material-name }
      {
        total-quantity: (+ (get total-quantity current-inventory) quantity),
        used-quantity: (get used-quantity current-inventory),
        available-quantity: (+ (get available-quantity current-inventory) quantity)
      }
    )
    
    ;; Update stage spent amount
    (map-set construction-stages
      { contract-id: contract-id, stage-id: stage-id }
      (merge stage-data { spent-amount: (+ (get spent-amount stage-data) total-cost) })
    )
    
    (var-set material-counter new-material-id)
    (ok new-material-id)
  )
)

;; Verify material quality
(define-public (verify-material (material-id uint) (quality-rating uint))
  (let
    (
      (material-data (unwrap! (map-get? materials material-id) (err err-not-found)))
      (contract-id (get contract-id material-data))
    )
    (asserts! (can-verify-stage contract-id tx-sender) (err err-unauthorized))
    (asserts! (not (get is-verified material-data)) (err err-already-verified))
    (asserts! (<= quality-rating u10) (err err-invalid-amount))
    
    (map-set materials material-id
      (merge material-data 
        { 
          is-verified: true,
          quality-rating: quality-rating
        }
      )
    )
    
    (ok true)
  )
)

;; Use materials from inventory
(define-public (use-material (contract-id uint) (material-name (string-ascii 50)) (quantity uint))
  (let
    (
      (inventory (unwrap! (map-get? material-inventory { contract-id: contract-id, material-name: material-name }) (err err-not-found)))
    )
    (asserts! (is-contract-participant contract-id tx-sender) (err err-unauthorized))
    (asserts! (>= (get available-quantity inventory) quantity) (err err-material-shortage))
    
    (map-set material-inventory
      { contract-id: contract-id, material-name: material-name }
      {
        total-quantity: (get total-quantity inventory),
        used-quantity: (+ (get used-quantity inventory) quantity),
        available-quantity: (- (get available-quantity inventory) quantity)
      }
    )
    
    (ok true)
  )
)

;; Complete a construction stage
(define-public (complete-stage (contract-id uint) (stage-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
      (stage-data (unwrap! (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id }) (err err-not-found)))
    )
    (asserts! (is-contract-participant contract-id tx-sender) (err err-unauthorized))
    (asserts! (get is-active contract-data) (err err-invalid-status))
    (asserts! (not (get is-completed stage-data)) (err err-already-verified))
    
    (map-set construction-stages
      { contract-id: contract-id, stage-id: stage-id }
      (merge stage-data 
        {
          is-completed: true,
          completion-block: stacks-block-height
        }
      )
    )
    
    (ok true)
  )
)

;; Verify stage completion
(define-public (verify-stage (contract-id uint) (stage-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
      (stage-data (unwrap! (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id }) (err err-not-found)))
    )
    (asserts! (can-verify-stage contract-id tx-sender) (err err-unauthorized))
    (asserts! (get is-completed stage-data) (err err-stage-not-complete))
    (asserts! (not (get is-verified stage-data)) (err err-already-verified))
    
    (map-set construction-stages
      { contract-id: contract-id, stage-id: stage-id }
      (merge stage-data 
        {
          is-verified: true,
          verifier: (some tx-sender)
        }
      )
    )
    
    ;; Update contract current stage
    (if (< (get current-stage contract-data) stage-id)
      (map-set construction-contracts contract-id
        (merge contract-data { current-stage: stage-id })
      )
      true
    )
    
    (ok true)
  )
)

;; Create payment record
(define-public (create-payment
  (contract-id uint)
  (stage-id uint)
  (recipient principal)
  (amount uint)
  (payment-type (string-ascii 30))
  (notes (string-ascii 150)))
  (let
    (
      (new-payment-id (+ (var-get payment-counter) u1))
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
    )
    (asserts! (can-approve-payment contract-id tx-sender) (err err-unauthorized))
    (asserts! (get is-active contract-data) (err err-invalid-status))
    (asserts! (<= amount (get remaining-budget contract-data)) (err err-insufficient-funds))
    (asserts! (> amount u0) (err err-invalid-amount))
    
    (map-set payments new-payment-id
      {
        contract-id: contract-id,
        stage-id: stage-id,
        payer: tx-sender,
        recipient: recipient,
        amount: amount,
        payment-type: payment-type,
        block-height: stacks-block-height,
        is-released: false,
        is-disputed: false,
        notes: notes
      }
    )
    
    (var-set payment-counter new-payment-id)
    (ok new-payment-id)
  )
)

;; Release payment
(define-public (release-payment (payment-id uint))
  (let
    (
      (payment-data (unwrap! (map-get? payments payment-id) (err err-not-found)))
      (contract-id (get contract-id payment-data))
      (stage-id (get stage-id payment-data))
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
      (stage-data (unwrap! (map-get? construction-stages { contract-id: contract-id, stage-id: stage-id }) (err err-not-found)))
    )
    (asserts! (can-approve-payment contract-id tx-sender) (err err-unauthorized))
    (asserts! (not (get is-released payment-data)) (err err-payment-locked))
    (asserts! (get is-verified stage-data) (err err-stage-not-complete))
    
    ;; Update payment status
    (map-set payments payment-id
      (merge payment-data { is-released: true })
    )
    
    ;; Update contract remaining budget
    (map-set construction-contracts contract-id
      (merge contract-data 
        { 
          remaining-budget: (- (get remaining-budget contract-data) (get amount payment-data))
        }
      )
    )
    
    (ok true)
  )
)

;; Dispute payment
(define-public (dispute-payment (payment-id uint))
  (let
    (
      (payment-data (unwrap! (map-get? payments payment-id) (err err-not-found)))
      (contract-id (get contract-id payment-data))
    )
    (asserts! (is-contract-participant contract-id tx-sender) (err err-unauthorized))
    (asserts! (not (get is-released payment-data)) (err err-payment-locked))
    
    (map-set payments payment-id
      (merge payment-data { is-disputed: true })
    )
    
    (ok true)
  )
)

;; Add participant to contract
(define-public (add-participant
  (contract-id uint)
  (participant principal)
  (role (string-ascii 20))
  (can-verify bool)
  (can-approve bool))
  (let
    (
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
    )
    (asserts! (or (is-eq tx-sender (get client contract-data)) (is-eq tx-sender contract-owner)) (err err-unauthorized))
    (asserts! (is-none (map-get? contract-participants { contract-id: contract-id, participant: participant })) (err err-already-exists))
    
    (map-set contract-participants
      { contract-id: contract-id, participant: participant }
      {
        role: role,
        can-verify: can-verify,
        can-approve-payments: can-approve,
        added-at: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Complete entire construction project
(define-public (complete-project (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? construction-contracts contract-id) (err err-not-found)))
    )
    (asserts! (or (is-eq tx-sender (get client contract-data)) (is-eq tx-sender (get contractor contract-data))) (err err-unauthorized))
    (asserts! (get is-active contract-data) (err err-invalid-status))
    (asserts! (>= (get current-stage contract-data) (get total-stages contract-data)) (err err-stage-not-complete))
    
    (map-set construction-contracts contract-id
      (merge contract-data 
        {
          is-active: false,
          is-completed: true
        }
      )
    )
    
    (ok true)
  )
)

;; title: construction-manager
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

