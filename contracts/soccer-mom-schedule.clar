;; Digital Soccer Mom Schedule - Carpool Coordinator
;; Manages ride assignments, emergency contacts, and equipment sharing

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID_INPUT (err u102))

(define-data-var contract-owner principal tx-sender)

(define-map events
  { event-id: uint }
  {
    event-type: (string-ascii 20),
    date: uint,
    location: (string-ascii 100),
    organizer: principal
  })

(define-map ride-assignments
  { event-id: uint, player-id: uint }
  {
    driver: principal,
    pickup-time: uint,
    notes: (string-ascii 200)
  })

(define-map emergency-contacts
  { player-id: uint }
  {
    name: (string-ascii 50),
    phone: (string-ascii 15),
    relationship: (string-ascii 20)
  })

(define-map equipment-sharing
  { equipment-id: uint }
  {
    item-name: (string-ascii 50),
    owner: principal,
    available: bool,
    borrower: (optional principal)
  })

(define-data-var next-event-id uint u1)
(define-data-var next-equipment-id uint u1)

;; Event Management
(define-public (create-event (event-type (string-ascii 20)) (date uint) (location (string-ascii 100)))
  (let ((event-id (var-get next-event-id)))
    (map-set events
      { event-id: event-id }
      {
        event-type: event-type,
        date: date,
        location: location,
        organizer: tx-sender
      })
    (var-set next-event-id (+ event-id u1))
    (ok event-id)))

;; Ride Assignment
(define-public (assign-ride (event-id uint) (player-id uint) (driver principal) (pickup-time uint) (notes (string-ascii 200)))
  (begin
    (asserts! (is-some (map-get? events { event-id: event-id })) ERR_NOT_FOUND)
    (map-set ride-assignments
      { event-id: event-id, player-id: player-id }
      {
        driver: driver,
        pickup-time: pickup-time,
        notes: notes
      })
    (ok true)))

;; Emergency Contacts
(define-public (set-emergency-contact (player-id uint) (name (string-ascii 50)) (phone (string-ascii 15)) (relationship (string-ascii 20)))
  (begin
    (map-set emergency-contacts
      { player-id: player-id }
      {
        name: name,
        phone: phone,
        relationship: relationship
      })
    (ok true)))

;; Equipment Sharing
(define-public (share-equipment (item-name (string-ascii 50)))
  (let ((equipment-id (var-get next-equipment-id)))
    (map-set equipment-sharing
      { equipment-id: equipment-id }
      {
        item-name: item-name,
        owner: tx-sender,
        available: true,
        borrower: none
      })
    (var-set next-equipment-id (+ equipment-id u1))
    (ok equipment-id)))

(define-public (borrow-equipment (equipment-id uint))
  (match (map-get? equipment-sharing { equipment-id: equipment-id })
    equipment
    (if (get available equipment)
      (begin
        (map-set equipment-sharing
          { equipment-id: equipment-id }
          (merge equipment { available: false, borrower: (some tx-sender) }))
        (ok true))
      ERR_UNAUTHORIZED)
    ERR_NOT_FOUND))

(define-public (return-equipment (equipment-id uint))
  (match (map-get? equipment-sharing { equipment-id: equipment-id })
    equipment
    (if (is-eq (some tx-sender) (get borrower equipment))
      (begin
        (map-set equipment-sharing
          { equipment-id: equipment-id }
          (merge equipment { available: true, borrower: none }))
        (ok true))
      ERR_UNAUTHORIZED)
    ERR_NOT_FOUND))

;; Read-only functions
(define-read-only (get-event (event-id uint))
  (map-get? events { event-id: event-id }))

(define-read-only (get-ride-assignment (event-id uint) (player-id uint))
  (map-get? ride-assignments { event-id: event-id, player-id: player-id }))

(define-read-only (get-emergency-contact (player-id uint))
  (map-get? emergency-contacts { player-id: player-id }))

(define-read-only (get-equipment (equipment-id uint))
  (map-get? equipment-sharing { equipment-id: equipment-id }))
