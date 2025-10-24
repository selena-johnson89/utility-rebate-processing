(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))

(define-map applications
  { application-id: uint }
  {
    applicant: principal,
    program-type: (string-ascii 50),
    amount-requested: uint,
    status: (string-ascii 20),
    submitted-at: uint,
    verified: bool,
    payment-completed: bool
  }
)

(define-map administrators
  { admin: principal }
  { active: bool }
)

(define-data-var next-application-id uint u1)
(define-data-var total-applications uint u0)
(define-data-var total-disbursed uint u0)

(define-public (add-administrator (admin principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set administrators { admin: admin } { active: true }))
  )
)

(define-public (submit-application (program-type (string-ascii 50)) (amount-requested uint))
  (let
    (
      (application-id (var-get next-application-id))
    )
    (asserts! (> amount-requested u0) err-invalid-status)
    (map-set applications
      { application-id: application-id }
      {
        applicant: tx-sender,
        program-type: program-type,
        amount-requested: amount-requested,
        status: "pending",
        submitted-at: stacks-block-height,
        verified: false,
        payment-completed: false
      }
    )
    (var-set next-application-id (+ application-id u1))
    (var-set total-applications (+ (var-get total-applications) u1))
    (ok application-id)
  )
)

(define-public (verify-application (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (is-admin (default-to false (get active (map-get? administrators { admin: tx-sender }))))
    )
    (asserts! (or is-admin (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (is-eq (get status application) "pending") err-invalid-status)
    (ok (map-set applications
      { application-id: application-id }
      (merge application { verified: true, status: "verified" })
    ))
  )
)

(define-public (process-payment (application-id uint))
  (let
    (
      (application (unwrap! (map-get? applications { application-id: application-id }) err-not-found))
      (is-admin (default-to false (get active (map-get? administrators { admin: tx-sender }))))
    )
    (asserts! (or is-admin (is-eq tx-sender contract-owner)) err-unauthorized)
    (asserts! (get verified application) err-invalid-status)
    (asserts! (not (get payment-completed application)) err-invalid-status)
    (var-set total-disbursed (+ (var-get total-disbursed) (get amount-requested application)))
    (ok (map-set applications
      { application-id: application-id }
      (merge application { payment-completed: true, status: "completed" })
    ))
  )
)

(define-read-only (get-application (application-id uint))
  (ok (map-get? applications { application-id: application-id }))
)

(define-read-only (get-total-disbursed)
  (ok (var-get total-disbursed))
)

(define-read-only (get-total-applications)
  (ok (var-get total-applications))
)

(define-read-only (is-administrator (admin principal))
  (ok (default-to false (get active (map-get? administrators { admin: admin }))))
)


;; title: rebate-platform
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

