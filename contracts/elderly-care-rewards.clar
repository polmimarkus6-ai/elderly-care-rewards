;; Tokenized Elderly Care Volunteer Program
;; A system that rewards volunteers for time spent helping verified elderly individuals

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-registered (err u102))
(define-constant err-not-registered (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-insufficient-balance (err u105))
(define-constant err-already-validated (err u106))
(define-constant err-not-validated (err u107))
(define-constant err-invalid-session (err u108))
(define-constant err-elderly-not-verified (err u109))
(define-constant err-already-initialized (err u110))
(define-constant err-not-initialized (err u111))
(define-constant err-invalid-hours (err u112))

;; Data Variables
(define-data-var contract-initialized bool false)
(define-data-var total-volunteers uint u0)
(define-data-var total-elderly uint u0)
(define-data-var total-sessions uint u0)
(define-data-var total-hours-logged uint u0)
(define-data-var total-rewards-distributed uint u0)
(define-data-var reward-per-hour uint u10) ;; 10 tokens per hour
(define-data-var token-reserve uint u0)

;; Data Maps

;; Volunteer information storage
(define-map volunteers
  principal
  {
    name: (string-ascii 50),
    registered-at: uint,
    total-hours: uint,
    total-rewards: uint,
    rewards-withdrawn: uint,
    active-sessions: uint,
    validated-sessions: uint,
    is-active: bool
  }
)

;; Elderly recipient information
(define-map elderly-recipients
  principal
  {
    name: (string-ascii 50),
    age: uint,
    verified-at: uint,
    verified-by: principal,
    total-care-hours: uint,
    total-volunteers: uint,
    is-verified: bool,
    address: (string-ascii 100)
  }
)

;; Care session tracking
(define-map care-sessions
  uint
  {
    volunteer: principal,
    elderly: principal,
    hours: uint,
    timestamp: uint,
    validated: bool,
    validated-by: (optional principal),
    validated-at: (optional uint),
    reward-amount: uint,
    description: (string-ascii 200)
  }
)

;; Track session IDs by volunteer
(define-map volunteer-sessions
  { volunteer: principal, session-id: uint }
  bool
)

;; Track session IDs by elderly recipient
(define-map elderly-sessions
  { elderly: principal, session-id: uint }
  bool
)

;; Volunteer pending rewards (earned but not withdrawn)
(define-map volunteer-pending-rewards
  principal
  uint
)

;; Private Functions

;; Calculate reward based on hours
(define-private (calculate-reward (hours uint))
  (* hours (var-get reward-per-hour))
)

;; Check if volunteer exists and is active
(define-private (is-volunteer-active (volunteer principal))
  (match (map-get? volunteers volunteer)
    volunteer-data (get is-active volunteer-data)
    false
  )
)

;; Check if elderly is verified
(define-private (is-elderly-verified (elderly principal))
  (match (map-get? elderly-recipients elderly)
    elderly-data (get is-verified elderly-data)
    false
  )
)

;; Public Functions

;; Initialize the contract with token reserve
(define-public (initialize-contract (initial-reserve uint) (initial-reward-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (var-get contract-initialized)) err-already-initialized)
    (asserts! (> initial-reserve u0) err-invalid-amount)
    (asserts! (> initial-reward-rate u0) err-invalid-amount)
    (var-set contract-initialized true)
    (var-set token-reserve initial-reserve)
    (var-set reward-per-hour initial-reward-rate)
    (ok true)
  )
)

;; Register a new volunteer
(define-public (register-volunteer (name (string-ascii 50)))
  (let
    (
      (volunteer tx-sender)
    )
    (asserts! (var-get contract-initialized) err-not-initialized)
    (asserts! (is-none (map-get? volunteers volunteer)) err-already-registered)
    (map-set volunteers volunteer
      {
        name: name,
        registered-at: stacks-block-height,
        total-hours: u0,
        total-rewards: u0,
        rewards-withdrawn: u0,
        active-sessions: u0,
        validated-sessions: u0,
        is-active: true
      }
    )
    (var-set total-volunteers (+ (var-get total-volunteers) u1))
    (ok true)
  )
)

;; Register and verify an elderly recipient (admin only)
(define-public (register-elderly (elderly principal) (name (string-ascii 50)) (age uint) (address (string-ascii 100)))
  (begin
    (asserts! (var-get contract-initialized) err-not-initialized)
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? elderly-recipients elderly)) err-already-registered)
    (asserts! (>= age u60) err-invalid-amount)
    (map-set elderly-recipients elderly
      {
        name: name,
        age: age,
        verified-at: stacks-block-height,
        verified-by: tx-sender,
        total-care-hours: u0,
        total-volunteers: u0,
        is-verified: true,
        address: address
      }
    )
    (var-set total-elderly (+ (var-get total-elderly) u1))
    (ok true)
  )
)

;; Log a care session
(define-public (log-care-session (elderly principal) (hours uint) (description (string-ascii 200)))
  (let
    (
      (volunteer tx-sender)
      (session-id (+ (var-get total-sessions) u1))
      (reward (calculate-reward hours))
    )
    (asserts! (var-get contract-initialized) err-not-initialized)
    (asserts! (is-volunteer-active volunteer) err-not-registered)
    (asserts! (is-elderly-verified elderly) err-elderly-not-verified)
    (asserts! (and (> hours u0) (<= hours u24)) err-invalid-hours)
    (asserts! (<= reward (var-get token-reserve)) err-insufficient-balance)
    
    ;; Create session record
    (map-set care-sessions session-id
      {
        volunteer: volunteer,
        elderly: elderly,
        hours: hours,
        timestamp: stacks-block-height,
        validated: false,
        validated-by: none,
        validated-at: none,
        reward-amount: reward,
        description: description
      }
    )
    
    ;; Link session to volunteer and elderly
    (map-set volunteer-sessions { volunteer: volunteer, session-id: session-id } true)
    (map-set elderly-sessions { elderly: elderly, session-id: session-id } true)
    
    ;; Update volunteer stats
    (map-set volunteers volunteer
      (merge (unwrap-panic (map-get? volunteers volunteer))
        {
          active-sessions: (+ (get active-sessions (unwrap-panic (map-get? volunteers volunteer))) u1)
        }
      )
    )
    
    (var-set total-sessions session-id)
    (ok session-id)
  )
)

;; Validate a care session (admin only)
(define-public (validate-session (session-id uint))
  (let
    (
      (session (unwrap! (map-get? care-sessions session-id) err-not-found))
      (volunteer (get volunteer session))
      (elderly (get elderly session))
      (hours (get hours session))
      (reward (get reward-amount session))
      (volunteer-data (unwrap! (map-get? volunteers volunteer) err-not-registered))
      (elderly-data (unwrap! (map-get? elderly-recipients elderly) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get validated session)) err-already-validated)
    
    ;; Update session as validated
    (map-set care-sessions session-id
      (merge session
        {
          validated: true,
          validated-by: (some tx-sender),
          validated-at: (some stacks-block-height)
        }
      )
    )
    
    ;; Update volunteer statistics
    (map-set volunteers volunteer
      (merge volunteer-data
        {
          total-hours: (+ (get total-hours volunteer-data) hours),
          total-rewards: (+ (get total-rewards volunteer-data) reward),
          validated-sessions: (+ (get validated-sessions volunteer-data) u1)
        }
      )
    )
    
    ;; Update elderly statistics
    (map-set elderly-recipients elderly
      (merge elderly-data
        {
          total-care-hours: (+ (get total-care-hours elderly-data) hours)
        }
      )
    )
    
    ;; Add to pending rewards
    (map-set volunteer-pending-rewards volunteer
      (+ (default-to u0 (map-get? volunteer-pending-rewards volunteer)) reward)
    )
    
    ;; Update global statistics
    (var-set total-hours-logged (+ (var-get total-hours-logged) hours))
    (var-set total-rewards-distributed (+ (var-get total-rewards-distributed) reward))
    (var-set token-reserve (- (var-get token-reserve) reward))
    
    (ok true)
  )
)

;; Withdraw accumulated rewards
(define-public (withdraw-rewards)
  (let
    (
      (volunteer tx-sender)
      (pending (default-to u0 (map-get? volunteer-pending-rewards volunteer)))
      (volunteer-data (unwrap! (map-get? volunteers volunteer) err-not-registered))
    )
    (asserts! (> pending u0) err-insufficient-balance)
    
    ;; Update volunteer withdrawn amount
    (map-set volunteers volunteer
      (merge volunteer-data
        {
          rewards-withdrawn: (+ (get rewards-withdrawn volunteer-data) pending)
        }
      )
    )
    
    ;; Clear pending rewards
    (map-set volunteer-pending-rewards volunteer u0)
    
    (ok pending)
  )
)

;; Update reward rate (admin only)
(define-public (update-reward-rate (new-rate uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-rate u0) err-invalid-amount)
    (var-set reward-per-hour new-rate)
    (ok true)
  )
)

;; Add tokens to reserve (admin only)
(define-public (add-to-reserve (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> amount u0) err-invalid-amount)
    (var-set token-reserve (+ (var-get token-reserve) amount))
    (ok true)
  )
)

;; Deactivate volunteer account
(define-public (deactivate-volunteer)
  (let
    (
      (volunteer tx-sender)
      (volunteer-data (unwrap! (map-get? volunteers volunteer) err-not-registered))
    )
    (map-set volunteers volunteer
      (merge volunteer-data { is-active: false })
    )
    (ok true)
  )
)

;; Reactivate volunteer account
(define-public (reactivate-volunteer)
  (let
    (
      (volunteer tx-sender)
      (volunteer-data (unwrap! (map-get? volunteers volunteer) err-not-registered))
    )
    (map-set volunteers volunteer
      (merge volunteer-data { is-active: true })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get volunteer information
(define-read-only (get-volunteer-info (volunteer principal))
  (ok (map-get? volunteers volunteer))
)

;; Get elderly recipient information
(define-read-only (get-elderly-info (elderly principal))
  (ok (map-get? elderly-recipients elderly))
)

;; Get care session details
(define-read-only (get-session-details (session-id uint))
  (ok (map-get? care-sessions session-id))
)

;; Get volunteer pending rewards
(define-read-only (get-pending-rewards (volunteer principal))
  (ok (default-to u0 (map-get? volunteer-pending-rewards volunteer)))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
  (ok {
    total-volunteers: (var-get total-volunteers),
    total-elderly: (var-get total-elderly),
    total-sessions: (var-get total-sessions),
    total-hours-logged: (var-get total-hours-logged),
    total-rewards-distributed: (var-get total-rewards-distributed),
    reward-per-hour: (var-get reward-per-hour),
    token-reserve: (var-get token-reserve),
    initialized: (var-get contract-initialized)
  })
)

;; Check if volunteer is registered
(define-read-only (is-volunteer-registered (volunteer principal))
  (ok (is-some (map-get? volunteers volunteer)))
)

;; Check if elderly is registered
(define-read-only (is-elderly-registered (elderly principal))
  (ok (is-some (map-get? elderly-recipients elderly)))
)

;; Get current reward rate
(define-read-only (get-reward-rate)
  (ok (var-get reward-per-hour))
)

;; Get token reserve balance
(define-read-only (get-reserve-balance)
  (ok (var-get token-reserve))
)

;; Check if contract is initialized
(define-read-only (is-contract-initialized)
  (ok (var-get contract-initialized))
)

;; Calculate potential reward for hours
(define-read-only (calculate-potential-reward (hours uint))
  (ok (calculate-reward hours))
)

;; title: elderly-care-rewards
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

