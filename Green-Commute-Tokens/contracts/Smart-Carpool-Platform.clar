;; Decentralized Carpooling Rewards Smart Contract
;; This contract manages a tokenized carpooling rewards system where users earn tokens for participating in carpooling activities

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-INSUFFICIENT-BALANCE (err u101))
(define-constant ERR-RIDE-NOT-FOUND (err u102))
(define-constant ERR-RIDE-ALREADY-COMPLETED (err u103))
(define-constant ERR-RIDE-ALREADY-CANCELLED (err u104))
(define-constant ERR-INVALID-PARTICIPANT (err u105))
(define-constant ERR-RIDE-CAPACITY-EXCEEDED (err u106))
(define-constant ERR-RIDE-NOT-ACTIVE (err u107))
(define-constant ERR-INVALID-AMOUNT (err u108))
(define-constant ERR-USER-NOT-REGISTERED (err u109))
(define-constant ERR-USER-ALREADY-REGISTERED (err u110))
(define-constant ERR-INVALID-COORDINATES (err u111))
(define-constant ERR-RIDE-ALREADY-JOINED (err u112))
(define-constant ERR-CANNOT-JOIN-OWN-RIDE (err u113))
(define-constant ERR-RIDE-NOT-STARTED (err u114))
(define-constant ERR-VALIDATION-EXPIRED (err u115))

;; Contract constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant TOKEN-NAME "CarpoolReward")
(define-constant TOKEN-SYMBOL "CPR")
(define-constant TOKEN-DECIMALS u6)
(define-constant BASE-REWARD u1000000) ;; 1 token with 6 decimals
(define-constant DRIVER-BONUS-MULTIPLIER u2)
(define-constant DISTANCE-REWARD-RATE u100) ;; tokens per km
(define-constant VALIDATION-WINDOW u144) ;; blocks (~24 hours)

;; Coordinate validation constants
(define-constant MIN-LATITUDE -90000000) ;; -90.000000 degrees * 1000000
(define-constant MAX-LATITUDE 90000000)  ;; 90.000000 degrees * 1000000
(define-constant MIN-LONGITUDE -180000000) ;; -180.000000 degrees * 1000000
(define-constant MAX-LONGITUDE 180000000)  ;; 180.000000 degrees * 1000000

;; Token limits
(define-constant MAX-TOKEN-AMOUNT u1000000000000) ;; Maximum tokens that can be minted/transferred

;; Data variables for contract state
(define-data-var total-supply uint u0)
(define-data-var next-ride-id uint u1)
(define-data-var contract-balance uint u0)

;; User registration and profile data
(define-map users principal {
    registered: bool,
    reputation-score: uint,
    total-rides-completed: uint,
    total-distance-traveled: uint,
    carbon-credits-earned: uint
})

;; Token balances for users
(define-map token-balances principal uint)

;; Ride data structure with comprehensive information
(define-map rides uint {
    driver: principal,
    origin-lat: int,
    origin-lng: int,
    destination-lat: int,
    destination-lng: int,
    departure-time: uint,
    max-passengers: uint,
    current-passengers: uint,
    reward-per-passenger: uint,
    status: (string-ascii 20),
    distance-km: uint,
    created-at: uint
})

;; Track ride participants
(define-map ride-participants { ride-id: uint, participant: principal } {
    joined-at: uint,
    confirmed: bool,
    completed: bool
})

;; Ride completion validation system
(define-map ride-validations uint {
    completed-at: uint,
    validator: principal,
    distance-actual: uint,
    participants-confirmed: (list 10 principal)
})

;; Private function to validate coordinates
(define-private (is-valid-coordinate (lat int) (lng int))
    (and 
        (>= lat MIN-LATITUDE)
        (<= lat MAX-LATITUDE)
        (>= lng MIN-LONGITUDE)
        (<= lng MAX-LONGITUDE)
    )
)

;; Private function to validate token amount
(define-private (is-valid-token-amount (amount uint))
    (and (> amount u0) (<= amount MAX-TOKEN-AMOUNT))
)

;; Private function to validate principal (basic check for non-zero address)
(define-private (is-valid-principal (user principal))
    (not (is-eq user 'SP000000000000000000002Q6VF78))
)

;; Public function to register a new user in the system
(define-public (register-user)
    (let ((caller tx-sender))
        (if (is-some (map-get? users caller))
            ERR-USER-ALREADY-REGISTERED
            (begin
                (map-set users caller {
                    registered: true,
                    reputation-score: u100,
                    total-rides-completed: u0,
                    total-distance-traveled: u0,
                    carbon-credits-earned: u0
                })
                (ok true)
            )
        )
    )
)

;; Public function for users to create new carpooling rides
(define-public (create-ride (origin-lat int) (origin-lng int) (destination-lat int) (destination-lng int) 
                           (departure-time uint) (max-passengers uint) (distance-km uint))
    (let ((caller tx-sender)
          (ride-id (var-get next-ride-id)))
        (asserts! (is-user-registered caller) ERR-USER-NOT-REGISTERED)
        (asserts! (> max-passengers u0) ERR-INVALID-AMOUNT)
        (asserts! (> distance-km u0) ERR-INVALID-COORDINATES)
        (asserts! (> departure-time block-height) ERR-INVALID-AMOUNT)
        
        ;; Validate coordinates
        (asserts! (is-valid-coordinate origin-lat origin-lng) ERR-INVALID-COORDINATES)
        (asserts! (is-valid-coordinate destination-lat destination-lng) ERR-INVALID-COORDINATES)
        
        (map-set rides ride-id {
            driver: caller,
            origin-lat: origin-lat,
            origin-lng: origin-lng,
            destination-lat: destination-lat,
            destination-lng: destination-lng,
            departure-time: departure-time,
            max-passengers: max-passengers,
            current-passengers: u0,
            reward-per-passenger: (* distance-km DISTANCE-REWARD-RATE),
            status: "active",
            distance-km: distance-km,
            created-at: block-height
        })
        
        (var-set next-ride-id (+ ride-id u1))
        (ok ride-id)
    )
)

;; Public function for passengers to join available rides
(define-public (join-ride (ride-id uint))
    (let ((caller tx-sender)
          (ride-data (unwrap! (map-get? rides ride-id) ERR-RIDE-NOT-FOUND)))
        
        (asserts! (is-user-registered caller) ERR-USER-NOT-REGISTERED)
        (asserts! (not (is-eq caller (get driver ride-data))) ERR-CANNOT-JOIN-OWN-RIDE)
        (asserts! (is-eq (get status ride-data) "active") ERR-RIDE-NOT-ACTIVE)
        (asserts! (< (get current-passengers ride-data) (get max-passengers ride-data)) ERR-RIDE-CAPACITY-EXCEEDED)
        (asserts! (is-none (map-get? ride-participants { ride-id: ride-id, participant: caller })) ERR-RIDE-ALREADY-JOINED)
        
        (map-set ride-participants { ride-id: ride-id, participant: caller } {
            joined-at: block-height,
            confirmed: false,
            completed: false
        })
        
        (map-set rides ride-id 
            (merge ride-data { current-passengers: (+ (get current-passengers ride-data) u1) }))
        
        (ok true)
    )
)

;; Public function to complete and validate a ride
(define-public (complete-ride (ride-id uint) (actual-distance uint))
    (let ((caller tx-sender)
          (ride-data (unwrap! (map-get? rides ride-id) ERR-RIDE-NOT-FOUND)))
        
        (asserts! (is-eq caller (get driver ride-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status ride-data) "active") ERR-RIDE-ALREADY-COMPLETED)
        (asserts! (> actual-distance u0) ERR-INVALID-AMOUNT)
        
        (map-set rides ride-id 
            (merge ride-data { status: "completed" }))
        
        (map-set ride-validations ride-id {
            completed-at: block-height,
            validator: caller,
            distance-actual: actual-distance,
            participants-confirmed: (list)
        })
        
        (try! (distribute-rewards ride-id actual-distance))
        (ok true)
    )
)

;; Public function to cancel a ride before it starts
(define-public (cancel-ride (ride-id uint))
    (let ((caller tx-sender)
          (ride-data (unwrap! (map-get? rides ride-id) ERR-RIDE-NOT-FOUND)))
        
        (asserts! (is-eq caller (get driver ride-data)) ERR-NOT-AUTHORIZED)
        (asserts! (is-eq (get status ride-data) "active") ERR-RIDE-ALREADY-COMPLETED)
        
        (map-set rides ride-id 
            (merge ride-data { status: "cancelled" }))
        
        (ok true)
    )
)

;; Public function for contract owner to mint initial tokens
(define-public (mint-tokens (recipient principal) (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (asserts! (is-valid-token-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-principal recipient) ERR-INVALID-PARTICIPANT)
        
        (let ((current-balance (default-to u0 (map-get? token-balances recipient))))
            (map-set token-balances recipient (+ current-balance amount))
            (var-set total-supply (+ (var-get total-supply) amount))
            (ok true)
        )
    )
)

;; Public function for users to transfer tokens
(define-public (transfer-tokens (recipient principal) (amount uint))
    (let ((sender-balance (default-to u0 (map-get? token-balances tx-sender))))
        (asserts! (>= sender-balance amount) ERR-INSUFFICIENT-BALANCE)
        (asserts! (is-valid-token-amount amount) ERR-INVALID-AMOUNT)
        (asserts! (is-valid-principal recipient) ERR-INVALID-PARTICIPANT)
        
        (let ((recipient-balance (default-to u0 (map-get? token-balances recipient))))
            (map-set token-balances tx-sender (- sender-balance amount))
            (map-set token-balances recipient (+ recipient-balance amount))
            (ok true)
        )
    )
)

;; Private function to distribute rewards after ride completion
(define-private (distribute-rewards (ride-id uint) (actual-distance uint))
    (let ((ride-data (unwrap! (map-get? rides ride-id) ERR-RIDE-NOT-FOUND))
          (driver (get driver ride-data))
          (passenger-count (get current-passengers ride-data)))
        
        (let ((base-driver-reward (* actual-distance DISTANCE-REWARD-RATE DRIVER-BONUS-MULTIPLIER))
              (passenger-reward (* actual-distance DISTANCE-REWARD-RATE)))
            
            ;; Reward the driver with bonus multiplier
            (let ((driver-current-balance (default-to u0 (map-get? token-balances driver))))
                (map-set token-balances driver (+ driver-current-balance base-driver-reward))
                (var-set total-supply (+ (var-get total-supply) base-driver-reward))
            )
            
            ;; Update driver statistics
            (match (map-get? users driver)
                user-data (begin
                    (map-set users driver 
                        (merge user-data {
                            total-rides-completed: (+ (get total-rides-completed user-data) u1),
                            total-distance-traveled: (+ (get total-distance-traveled user-data) actual-distance),
                            reputation-score: (+ (get reputation-score user-data) u10)
                        }))
                    true)
                false
            )
            
            (ok true)
        )
    )
)

;; Private helper function to check if user is registered
(define-private (is-user-registered (user principal))
    (match (map-get? users user)
        user-data (get registered user-data)
        false
    )
)

;; Read-only function to get user profile information
(define-read-only (get-user-profile (user principal))
    (map-get? users user)
)

;; Read-only function to get user token balance
(define-read-only (get-token-balance (user principal))
    (default-to u0 (map-get? token-balances user))
)

;; Read-only function to get ride details
(define-read-only (get-ride-details (ride-id uint))
    (map-get? rides ride-id)
)

;; Read-only function to check if user is participant in a ride
(define-read-only (is-ride-participant (ride-id uint) (user principal))
    (is-some (map-get? ride-participants { ride-id: ride-id, participant: user }))
)

;; Read-only function to get ride validation information
(define-read-only (get-ride-validation (ride-id uint))
    (map-get? ride-validations ride-id)
)

;; Read-only function to get contract statistics
(define-read-only (get-contract-stats)
    {
        total-supply: (var-get total-supply),
        next-ride-id: (var-get next-ride-id),
        contract-balance: (var-get contract-balance)
    }
)

;; Read-only function to get token information
(define-read-only (get-token-info)
    {
        name: TOKEN-NAME,
        symbol: TOKEN-SYMBOL,
        decimals: TOKEN-DECIMALS,
        total-supply: (var-get total-supply)
    }
)