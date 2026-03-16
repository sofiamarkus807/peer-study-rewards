;; Peer Study Rewards Platform
;; A token-incentivized educational platform where learners earn rewards by tutoring peers

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-invalid-rating (err u105))
(define-constant err-invalid-status (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-session-not-active (err u108))
(define-constant err-already-rated (err u109))
(define-constant err-tutor-inactive (err u110))
(define-constant err-invalid-duration (err u111))

;; Session status constants
(define-constant status-pending u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-cancelled u4)
(define-constant status-disputed u5)

;; Platform configuration
(define-constant platform-fee-percentage u5) ;; 5% platform fee
(define-constant min-rating-threshold u3) ;; Minimum 3-star rating
(define-constant bonus-rating-threshold u5) ;; 5-star rating gets bonus
(define-constant rating-bonus-percentage u10) ;; 10% bonus for excellent ratings

;; Data Variables
(define-data-var next-session-id uint u1)
(define-data-var total-sessions-completed uint u0)
(define-data-var platform-fee-collected uint u0)
(define-data-var contract-paused bool false)

;; Data Maps

;; Tutor profiles
(define-map tutors
  principal
  {
    subject: (string-ascii 50),
    rate-per-hour: uint,
    total-sessions: uint,
    completed-sessions: uint,
    total-earned: uint,
    average-rating: uint,
    total-ratings: uint,
    is-active: bool,
    registered-at: uint
  }
)

;; Student profiles
(define-map students
  principal
  {
    total-sessions: uint,
    completed-sessions: uint,
    total-spent: uint,
    average-rating: uint,
    total-ratings: uint,
    joined-at: uint
  }
)

;; Session records
(define-map sessions
  uint
  {
    tutor: principal,
    student: principal,
    subject: (string-ascii 50),
    duration-hours: uint,
    token-amount: uint,
    platform-fee: uint,
    status: uint,
    created-at: uint,
    started-at: uint,
    completed-at: uint,
    tutor-rated: bool,
    student-rated: bool
  }
)

;; Rating records
(define-map session-ratings
  uint
  {
    tutor-rating: uint,
    student-rating: uint,
    tutor-feedback: (string-ascii 200),
    student-feedback: (string-ascii 200)
  }
)

;; Session escrow balances
(define-map session-escrow
  uint
  uint
)

;; Helper Functions

;; Calculate platform fee
(define-private (calculate-platform-fee (amount uint))
  (/ (* amount platform-fee-percentage) u100)
)

;; Calculate tutor payment (amount minus platform fee)
(define-private (calculate-tutor-payment (amount uint))
  (- amount (calculate-platform-fee amount))
)

;; Calculate bonus for excellent rating
(define-private (calculate-rating-bonus (amount uint))
  (/ (* amount rating-bonus-percentage) u100)
)

;; Check if contract is paused
(define-private (check-not-paused)
  (ok (asserts! (not (var-get contract-paused)) err-unauthorized))
)

;; Read-only Functions

;; Get tutor profile
(define-read-only (get-tutor (tutor-address principal))
  (map-get? tutors tutor-address)
)

;; Get student profile
(define-read-only (get-student (student-address principal))
  (map-get? students student-address)
)

;; Get session details
(define-read-only (get-session (session-id uint))
  (map-get? sessions session-id)
)

;; Get session rating
(define-read-only (get-session-rating (session-id uint))
  (map-get? session-ratings session-id)
)

;; Get session escrow amount
(define-read-only (get-session-escrow (session-id uint))
  (default-to u0 (map-get? session-escrow session-id))
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-sessions: (var-get total-sessions-completed),
    platform-fees: (var-get platform-fee-collected),
    is-paused: (var-get contract-paused),
    next-session-id: (var-get next-session-id)
  }
)

;; Check if tutor is registered and active
(define-read-only (is-active-tutor (tutor-address principal))
  (match (map-get? tutors tutor-address)
    tutor-data (get is-active tutor-data)
    false
  )
)

;; Public Functions

;; Register as a tutor
(define-public (register-tutor (subject (string-ascii 50)) (rate-per-hour uint))
  (begin
    (try! (check-not-paused))
    (asserts! (> rate-per-hour u0) err-invalid-amount)
    (asserts! (is-none (map-get? tutors tx-sender)) err-already-exists)
    
    (ok (map-set tutors tx-sender {
      subject: subject,
      rate-per-hour: rate-per-hour,
      total-sessions: u0,
      completed-sessions: u0,
      total-earned: u0,
      average-rating: u0,
      total-ratings: u0,
      is-active: true,
      registered-at: stacks-block-height
    }))
  )
)

;; Update tutor profile
(define-public (update-tutor-profile (subject (string-ascii 50)) (rate-per-hour uint) (is-active bool))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tx-sender) err-not-found))
    )
    (try! (check-not-paused))
    (asserts! (> rate-per-hour u0) err-invalid-amount)
    
    (ok (map-set tutors tx-sender (merge tutor-data {
      subject: subject,
      rate-per-hour: rate-per-hour,
      is-active: is-active
    })))
  )
)

;; Book a tutoring session
(define-public (book-session (tutor-address principal) (subject (string-ascii 50)) (duration-hours uint))
  (let
    (
      (tutor-data (unwrap! (map-get? tutors tutor-address) err-not-found))
      (session-id (var-get next-session-id))
      (token-amount (* (get rate-per-hour tutor-data) duration-hours))
      (platform-fee (calculate-platform-fee token-amount))
      (student-data (default-to 
        {
          total-sessions: u0,
          completed-sessions: u0,
          total-spent: u0,
          average-rating: u0,
          total-ratings: u0,
          joined-at: stacks-block-height
        }
        (map-get? students tx-sender)
      ))
    )
    (try! (check-not-paused))
    (asserts! (not (is-eq tutor-address tx-sender)) err-unauthorized)
    (asserts! (get is-active tutor-data) err-tutor-inactive)
    (asserts! (> duration-hours u0) err-invalid-duration)
    (asserts! (> token-amount u0) err-invalid-amount)
    
    ;; Transfer tokens to contract escrow
    (try! (stx-transfer? token-amount tx-sender (as-contract tx-sender)))
    
    ;; Create session record
    (map-set sessions session-id {
      tutor: tutor-address,
      student: tx-sender,
      subject: subject,
      duration-hours: duration-hours,
      token-amount: token-amount,
      platform-fee: platform-fee,
      status: status-pending,
      created-at: stacks-block-height,
      started-at: u0,
      completed-at: u0,
      tutor-rated: false,
      student-rated: false
    })
    
    ;; Store escrow amount
    (map-set session-escrow session-id token-amount)
    
    ;; Update tutor stats
    (map-set tutors tutor-address (merge tutor-data {
      total-sessions: (+ (get total-sessions tutor-data) u1)
    }))
    
    ;; Update student stats
    (map-set students tx-sender (merge student-data {
      total-sessions: (+ (get total-sessions student-data) u1)
    }))
    
    ;; Increment session ID
    (var-set next-session-id (+ session-id u1))
    
    (ok session-id)
  )
)

;; Start a session (tutor accepts)
(define-public (start-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
    )
    (try! (check-not-paused))
    (asserts! (is-eq (get tutor session-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session-data) status-pending) err-invalid-status)
    
    (ok (map-set sessions session-id (merge session-data {
      status: status-active,
      started-at: stacks-block-height
    })))
  )
)

;; Complete a session (tutor marks as complete)
(define-public (complete-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
    )
    (try! (check-not-paused))
    (asserts! (is-eq (get tutor session-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session-data) status-active) err-session-not-active)
    
    (ok (map-set sessions session-id (merge session-data {
      status: status-completed,
      completed-at: stacks-block-height
    })))
  )
)

;; Verify session outcome and release payment (student verifies)
(define-public (verify-and-release-payment (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
      (escrow-amount (unwrap! (map-get? session-escrow session-id) err-not-found))
      (platform-fee (get platform-fee session-data))
      (tutor-payment (calculate-tutor-payment escrow-amount))
      (tutor-address (get tutor session-data))
      (tutor-data (unwrap! (map-get? tutors tutor-address) err-not-found))
      (student-data (unwrap! (map-get? students tx-sender) err-not-found))
    )
    (try! (check-not-paused))
    (asserts! (is-eq (get student session-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session-data) status-completed) err-invalid-status)
    
    ;; Transfer payment to tutor
    (try! (as-contract (stx-transfer? tutor-payment tx-sender tutor-address)))
    
    ;; Update platform fees
    (var-set platform-fee-collected (+ (var-get platform-fee-collected) platform-fee))
    
    ;; Update tutor stats
    (map-set tutors tutor-address (merge tutor-data {
      completed-sessions: (+ (get completed-sessions tutor-data) u1),
      total-earned: (+ (get total-earned tutor-data) tutor-payment)
    }))
    
    ;; Update student stats
    (map-set students tx-sender (merge student-data {
      completed-sessions: (+ (get completed-sessions student-data) u1),
      total-spent: (+ (get total-spent student-data) escrow-amount)
    }))
    
    ;; Clear escrow
    (map-delete session-escrow session-id)
    
    ;; Update global stats
    (var-set total-sessions-completed (+ (var-get total-sessions-completed) u1))
    
    (ok true)
  )
)

;; Rate tutor after session
(define-public (rate-tutor (session-id uint) (rating uint) (feedback (string-ascii 200)))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
      (tutor-address (get tutor session-data))
      (tutor-data (unwrap! (map-get? tutors tutor-address) err-not-found))
      (existing-rating (default-to 
        {
          tutor-rating: u0,
          student-rating: u0,
          tutor-feedback: "",
          student-feedback: ""
        }
        (map-get? session-ratings session-id)
      ))
      (new-total-ratings (+ (get total-ratings tutor-data) u1))
      (current-total (+ (* (get average-rating tutor-data) (get total-ratings tutor-data)) rating))
      (new-average (/ current-total new-total-ratings))
    )
    (try! (check-not-paused))
    (asserts! (is-eq (get student session-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session-data) status-completed) err-invalid-status)
    (asserts! (not (get tutor-rated session-data)) err-already-rated)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Update session rating record
    (map-set session-ratings session-id (merge existing-rating {
      tutor-rating: rating,
      tutor-feedback: feedback
    }))
    
    ;; Update session
    (map-set sessions session-id (merge session-data {
      tutor-rated: true
    }))
    
    ;; Update tutor average rating
    (map-set tutors tutor-address (merge tutor-data {
      average-rating: new-average,
      total-ratings: new-total-ratings
    }))
    
    ;; Pay bonus if rating is excellent
    (if (is-eq rating bonus-rating-threshold)
      (let
        (
          (bonus-amount (calculate-rating-bonus (get token-amount session-data)))
        )
        (if (>= (var-get platform-fee-collected) bonus-amount)
          (begin
            (try! (as-contract (stx-transfer? bonus-amount tx-sender tutor-address)))
            (var-set platform-fee-collected (- (var-get platform-fee-collected) bonus-amount))
            (ok true)
          )
          (ok true)
        )
      )
      (ok true)
    )
  )
)

;; Rate student after session
(define-public (rate-student (session-id uint) (rating uint) (feedback (string-ascii 200)))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
      (student-address (get student session-data))
      (student-data (unwrap! (map-get? students student-address) err-not-found))
      (existing-rating (default-to 
        {
          tutor-rating: u0,
          student-rating: u0,
          tutor-feedback: "",
          student-feedback: ""
        }
        (map-get? session-ratings session-id)
      ))
      (new-total-ratings (+ (get total-ratings student-data) u1))
      (current-total (+ (* (get average-rating student-data) (get total-ratings student-data)) rating))
      (new-average (/ current-total new-total-ratings))
    )
    (try! (check-not-paused))
    (asserts! (is-eq (get tutor session-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session-data) status-completed) err-invalid-status)
    (asserts! (not (get student-rated session-data)) err-already-rated)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    
    ;; Update session rating record
    (map-set session-ratings session-id (merge existing-rating {
      student-rating: rating,
      student-feedback: feedback
    }))
    
    ;; Update session
    (map-set sessions session-id (merge session-data {
      student-rated: true
    }))
    
    ;; Update student average rating
    (map-set students student-address (merge student-data {
      average-rating: new-average,
      total-ratings: new-total-ratings
    }))
    
    (ok true)
  )
)

;; Cancel session (before it starts)
(define-public (cancel-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
      (escrow-amount (unwrap! (map-get? session-escrow session-id) err-not-found))
      (student-address (get student session-data))
    )
    (try! (check-not-paused))
    (asserts! (is-eq (get student session-data) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status session-data) status-pending) err-invalid-status)
    
    ;; Refund student
    (try! (as-contract (stx-transfer? escrow-amount tx-sender student-address)))
    
    ;; Update session status
    (map-set sessions session-id (merge session-data {
      status: status-cancelled
    }))
    
    ;; Clear escrow
    (map-delete session-escrow session-id)
    
    (ok true)
  )
)

;; Dispute session (admin function)
(define-public (dispute-session (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
    )
    (try! (check-not-paused))
    (asserts! (or 
      (is-eq (get student session-data) tx-sender)
      (is-eq (get tutor session-data) tx-sender)
    ) err-unauthorized)
    
    (ok (map-set sessions session-id (merge session-data {
      status: status-disputed
    })))
  )
)

;; Resolve dispute and refund (owner only)
(define-public (resolve-dispute-refund (session-id uint))
  (let
    (
      (session-data (unwrap! (map-get? sessions session-id) err-not-found))
      (escrow-amount (unwrap! (map-get? session-escrow session-id) err-not-found))
      (student-address (get student session-data))
    )
    (try! (check-not-paused))
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-eq (get status session-data) status-disputed) err-invalid-status)
    
    ;; Refund student
    (try! (as-contract (stx-transfer? escrow-amount tx-sender student-address)))
    
    ;; Clear escrow
    (map-delete session-escrow session-id)
    
    (ok true)
  )
)

;; Withdraw platform fees (owner only)
(define-public (withdraw-platform-fees (amount uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= amount (var-get platform-fee-collected)) err-insufficient-balance)
    
    (try! (as-contract (stx-transfer? amount tx-sender contract-owner)))
    (var-set platform-fee-collected (- (var-get platform-fee-collected) amount))
    
    (ok true)
  )
)

;; Pause contract (owner only)
(define-public (pause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Unpause contract (owner only)
(define-public (unpause-contract)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set contract-paused false)
    (ok true)
  )
)

;; title: peer-study-platform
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

