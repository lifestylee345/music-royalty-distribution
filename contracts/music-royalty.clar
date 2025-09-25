;; Music Royalty Distribution Contract
;; A comprehensive platform for fair and transparent music royalty distribution

;; Constants
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_ARTIST_NOT_FOUND (err u101))
(define-constant ERR_TRACK_NOT_FOUND (err u102))
(define-constant ERR_ALBUM_NOT_FOUND (err u103))
(define-constant ERR_INVALID_SPLIT (err u104))
(define-constant ERR_INSUFFICIENT_FUNDS (err u105))
(define-constant ERR_ALREADY_EXISTS (err u106))
(define-constant ERR_INVALID_AMOUNT (err u107))
(define-constant ERR_NOT_OWNER (err u108))
(define-constant ERR_INVALID_PERCENTAGE (err u109))
(define-constant ERR_SPLITS_OVERFLOW (err u110))
(define-constant ERR_TRANSFER_PENDING (err u111))
(define-constant ERR_DISPUTE_ACTIVE (err u112))

(define-constant CONTRACT_OWNER tx-sender)
(define-constant PLATFORM_FEE_PERCENT u3) ;; 3% platform fee
(define-constant MIN_PAYOUT_AMOUNT u100) ;; 1 STX minimum payout
(define-constant MAX_SPLIT_PERCENT u10000) ;; 100% = 10000 basis points
(define-constant TRANSFER_LOCK_BLOCKS u1440) ;; ~1 day lock period

;; Data structures
(define-map artists
    principal
    {
        name: (string-ascii 100),
        bio: (string-ascii 500),
        genre: (string-ascii 50),
        country: (string-ascii 50),
        verified: bool,
        registration-block: uint,
        total-tracks: uint,
        total-earnings: uint,
        pending-royalties: uint,
        reputation-score: uint,
        social-media: (string-ascii 200)
    }
)

(define-map tracks
    uint ;; track-id
    {
        title: (string-ascii 200),
        artist: principal,
        duration: uint, ;; in seconds
        genre: (string-ascii 50),
        release-date: uint,
        metadata-uri: (string-ascii 500),
        total-plays: uint,
        total-revenue: uint,
        album-id: (optional uint),
        isrc: (string-ascii 20), ;; International Standard Recording Code
        status: (string-ascii 20), ;; "active", "archived", "disputed"
        creation-block: uint
    }
)

(define-map albums
    uint ;; album-id
    {
        title: (string-ascii 200),
        artist: principal,
        release-date: uint,
        total-tracks: uint,
        metadata-uri: (string-ascii 500),
        genre: (string-ascii 50),
        total-revenue: uint,
        label: (optional (string-ascii 100))
    }
)

(define-map track-collaborators
    {track-id: uint, collaborator: principal}
    {
        split-percentage: uint, ;; basis points (100% = 10000)
        role: (string-ascii 50), ;; "producer", "songwriter", "featured", "engineer"
        credited: bool,
        earnings: uint
    }
)

(define-map revenue-streams
    {track-id: uint, stream-id: uint}
    {
        source: (string-ascii 50), ;; "streaming", "download", "sync", "performance"
        amount: uint,
        date: uint,
        plays: uint,
        territory: (string-ascii 50),
        platform: (string-ascii 50)
    }
)

(define-map royalty-payments
    {recipient: principal, payment-id: uint}
    {
        amount: uint,
        track-id: uint,
        payment-date: uint,
        source-stream-id: uint,
        payment-type: (string-ascii 20) ;; "royalty", "advance", "bonus"
    }
)

(define-map ownership-history
    {track-id: uint, transfer-id: uint}
    {
        previous-owner: principal,
        new-owner: principal,
        transfer-date: uint,
        transfer-type: (string-ascii 20), ;; "sale", "gift", "inheritance"
        price: (optional uint)
    }
)

(define-map pending-transfers
    uint ;; transfer-id
    {
        track-id: uint,
        from: principal,
        to: principal,
        initiated-block: uint,
        price: uint,
        approved: bool
    }
)

(define-map disputes
    uint ;; dispute-id
    {
        track-id: uint,
        claimant: principal,
        respondent: principal,
        description: (string-ascii 500),
        status: (string-ascii 20), ;; "pending", "resolved", "rejected"
        creation-date: uint,
        resolution-date: (optional uint),
        escrow-amount: uint
    }
)

(define-map licenses
    {track-id: uint, licensee: principal}
    {
        license-type: (string-ascii 50), ;; "sync", "mechanical", "performance", "master"
        duration: uint, ;; in blocks
        fee: uint,
        territory: (string-ascii 50),
        start-block: uint,
        end-block: uint,
        active: bool
    }
)

;; Data variables
(define-data-var next-track-id uint u1)
(define-data-var next-album-id uint u1)
(define-data-var next-stream-id uint u1)
(define-data-var next-payment-id uint u1)
(define-data-var next-transfer-id uint u1)
(define-data-var next-dispute-id uint u1)
(define-data-var total-platform-earnings uint u0)
(define-data-var total-artists uint u0)
(define-data-var total-tracks uint u0)
(define-data-var total-revenue-distributed uint u0)

;; Private functions
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (calculate-platform-fee (amount uint))
    (/ (* amount PLATFORM_FEE_PERCENT) u100)
)

(define-private (calculate-split-amount (total-amount uint) (split-percentage uint))
    (/ (* total-amount split-percentage) MAX_SPLIT_PERCENT)
)

(define-private (validate-split-percentages (splits (list 10 uint)))
    (let (
        (total-splits (fold + splits u0))
    )
        (<= total-splits MAX_SPLIT_PERCENT)
    )
)

(define-private (update-artist-stats (artist principal) (amount uint) (action (string-ascii 10)))
    (match (map-get? artists artist)
        artist-data
            (if (is-eq action "earnings")
                (map-set artists artist
                    (merge artist-data {
                        total-earnings: (+ (get total-earnings artist-data) amount),
                        pending-royalties: (+ (get pending-royalties artist-data) amount)
                    })
                )
                (if (is-eq action "payout")
                    (map-set artists artist
                        (merge artist-data {
                            pending-royalties: (if (>= (get pending-royalties artist-data) amount)
                                                  (- (get pending-royalties artist-data) amount)
                                                  u0)
                        })
                    )
                    false
                )
            )
        false
    )
)

;; Public functions

;; Artist registration
(define-public (register-artist 
    (name (string-ascii 100))
    (bio (string-ascii 500))
    (genre (string-ascii 50))
    (country (string-ascii 50))
    (social-media (string-ascii 200))
)
    (begin
        (asserts! (is-none (map-get? artists tx-sender)) ERR_ALREADY_EXISTS)
        
        (map-set artists tx-sender {
            name: name,
            bio: bio,
            genre: genre,
            country: country,
            verified: false,
            registration-block: block-height,
            total-tracks: u0,
            total-earnings: u0,
            pending-royalties: u0,
            reputation-score: u100, ;; Starting reputation score
            social-media: social-media
        })
        
        (var-set total-artists (+ (var-get total-artists) u1))
        (ok true)
    )
)

;; Update artist profile
(define-public (update-artist-profile
    (name (string-ascii 100))
    (bio (string-ascii 500))
    (social-media (string-ascii 200))
)
    (let (
        (artist-data (unwrap! (map-get? artists tx-sender) ERR_ARTIST_NOT_FOUND))
    )
        (map-set artists tx-sender
            (merge artist-data {
                name: name,
                bio: bio,
                social-media: social-media
            })
        )
        (ok true)
    )
)

;; Verify artist (admin only)
(define-public (verify-artist (artist principal))
    (let (
        (artist-data (unwrap! (map-get? artists artist) ERR_ARTIST_NOT_FOUND))
    )
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        
        (map-set artists artist (merge artist-data {verified: true}))
        (ok true)
    )
)

;; Create album
(define-public (create-album
    (title (string-ascii 200))
    (release-date uint)
    (metadata-uri (string-ascii 500))
    (genre (string-ascii 50))
    (label (optional (string-ascii 100)))
)
    (let (
        (album-id (var-get next-album-id))
    )
        (asserts! (is-some (map-get? artists tx-sender)) ERR_ARTIST_NOT_FOUND)
        
        (map-set albums album-id {
            title: title,
            artist: tx-sender,
            release-date: release-date,
            total-tracks: u0,
            metadata-uri: metadata-uri,
            genre: genre,
            total-revenue: u0,
            label: label
        })
        
        (var-set next-album-id (+ album-id u1))
        (ok album-id)
    )
)

;; Register track
(define-public (register-track
    (title (string-ascii 200))
    (duration uint)
    (genre (string-ascii 50))
    (release-date uint)
    (metadata-uri (string-ascii 500))
    (isrc (string-ascii 20))
    (album-id (optional uint))
)
    (let (
        (track-id (var-get next-track-id))
        (artist-data (unwrap! (map-get? artists tx-sender) ERR_ARTIST_NOT_FOUND))
    )
        ;; Validate album exists if provided
        (if (is-some album-id)
            (begin
                (asserts! (is-some (map-get? albums (unwrap-panic album-id))) ERR_ALBUM_NOT_FOUND)
                true
            )
            true
        )
        
        (map-set tracks track-id {
            title: title,
            artist: tx-sender,
            duration: duration,
            genre: genre,
            release-date: release-date,
            metadata-uri: metadata-uri,
            total-plays: u0,
            total-revenue: u0,
            album-id: album-id,
            isrc: isrc,
            status: "active",
            creation-block: block-height
        })
        
        ;; Update artist track count
        (map-set artists tx-sender
            (merge artist-data {
                total-tracks: (+ (get total-tracks artist-data) u1)
            })
        )
        
        (var-set next-track-id (+ track-id u1))
        (var-set total-tracks (+ (var-get total-tracks) u1))
        (ok track-id)
    )
)

;; Add collaborator to track
(define-public (add-collaborator
    (track-id uint)
    (collaborator principal)
    (split-percentage uint)
    (role (string-ascii 50))
)
    (let (
        (track-data (unwrap! (map-get? tracks track-id) ERR_TRACK_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get artist track-data)) ERR_NOT_OWNER)
        (asserts! (<= split-percentage MAX_SPLIT_PERCENT) ERR_INVALID_PERCENTAGE)
        (asserts! (is-some (map-get? artists collaborator)) ERR_ARTIST_NOT_FOUND)
        
        (map-set track-collaborators {track-id: track-id, collaborator: collaborator} {
            split-percentage: split-percentage,
            role: role,
            credited: true,
            earnings: u0
        })
        
        (ok true)
    )
)

;; Distribute revenue for a track
(define-public (distribute-revenue
    (track-id uint)
    (total-amount uint)
    (source (string-ascii 50))
    (plays uint)
    (territory (string-ascii 50))
    (platform (string-ascii 50))
)
    (let (
        (track-data (unwrap! (map-get? tracks track-id) ERR_TRACK_NOT_FOUND))
        (stream-id (var-get next-stream-id))
        (platform-fee (calculate-platform-fee total-amount))
        (distributable-amount (- total-amount platform-fee))
        (artist (get artist track-data))
    )
        ;; Only contract owner or track artist can distribute revenue
        (asserts! (or (is-contract-owner) (is-eq tx-sender artist)) ERR_UNAUTHORIZED)
        (asserts! (> total-amount u0) ERR_INVALID_AMOUNT)
        
        ;; Record revenue stream
        (map-set revenue-streams {track-id: track-id, stream-id: stream-id} {
            source: source,
            amount: total-amount,
            date: block-height,
            plays: plays,
            territory: territory,
            platform: platform
        })
        
        ;; Update track statistics
        (map-set tracks track-id
            (merge track-data {
                total-plays: (+ (get total-plays track-data) plays),
                total-revenue: (+ (get total-revenue track-data) total-amount)
            })
        )
        
        ;; Distribute to artist (after collaborator splits)
        (update-artist-stats artist distributable-amount "earnings")
        
        ;; Update platform earnings
        (var-set total-platform-earnings (+ (var-get total-platform-earnings) platform-fee))
        (var-set total-revenue-distributed (+ (var-get total-revenue-distributed) total-amount))
        (var-set next-stream-id (+ stream-id u1))
        
        (ok stream-id)
    )
)

;; Claim pending royalties
(define-public (claim-royalties)
    (let (
        (artist-data (unwrap! (map-get? artists tx-sender) ERR_ARTIST_NOT_FOUND))
        (pending-amount (get pending-royalties artist-data))
        (payment-id (var-get next-payment-id))
    )
        (asserts! (>= pending-amount MIN_PAYOUT_AMOUNT) ERR_INSUFFICIENT_FUNDS)
        
        ;; Transfer funds to artist
        (try! (stx-transfer? pending-amount (as-contract tx-sender) tx-sender))
        
        ;; Record payment
        (map-set royalty-payments {recipient: tx-sender, payment-id: payment-id} {
            amount: pending-amount,
            track-id: u0, ;; General payout, not track-specific
            payment-date: block-height,
            source-stream-id: u0,
            payment-type: "royalty"
        })
        
        ;; Update artist stats
        (update-artist-stats tx-sender pending-amount "payout")
        
        (var-set next-payment-id (+ payment-id u1))
        (ok pending-amount)
    )
)

;; Transfer track ownership (with lock period)
(define-public (initiate-track-transfer
    (track-id uint)
    (new-owner principal)
    (price uint)
)
    (let (
        (track-data (unwrap! (map-get? tracks track-id) ERR_TRACK_NOT_FOUND))
        (transfer-id (var-get next-transfer-id))
    )
        (asserts! (is-eq tx-sender (get artist track-data)) ERR_NOT_OWNER)
        (asserts! (is-some (map-get? artists new-owner)) ERR_ARTIST_NOT_FOUND)
        
        (map-set pending-transfers transfer-id {
            track-id: track-id,
            from: tx-sender,
            to: new-owner,
            initiated-block: block-height,
            price: price,
            approved: false
        })
        
        (var-set next-transfer-id (+ transfer-id u1))
        (ok transfer-id)
    )
)

;; Approve track transfer
(define-public (approve-track-transfer (transfer-id uint))
    (let (
        (transfer-data (unwrap! (map-get? pending-transfers transfer-id) ERR_TRANSFER_PENDING))
        (track-id (get track-id transfer-data))
        (track-data (unwrap! (map-get? tracks track-id) ERR_TRACK_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get to transfer-data)) ERR_UNAUTHORIZED)
        (asserts! (not (get approved transfer-data)) ERR_ALREADY_EXISTS)
        (asserts! (>= block-height (+ (get initiated-block transfer-data) TRANSFER_LOCK_BLOCKS)) ERR_TRANSFER_PENDING)
        
        ;; Process payment if required
        (if (> (get price transfer-data) u0)
            (try! (stx-transfer? (get price transfer-data) tx-sender (get from transfer-data)))
            true
        )
        
        ;; Transfer ownership
        (map-set tracks track-id (merge track-data {artist: (get to transfer-data)}))
        
        ;; Record ownership history
        (map-set ownership-history {track-id: track-id, transfer-id: transfer-id} {
            previous-owner: (get from transfer-data),
            new-owner: (get to transfer-data),
            transfer-date: block-height,
            transfer-type: (if (> (get price transfer-data) u0) "sale" "gift"),
            price: (if (> (get price transfer-data) u0) (some (get price transfer-data)) none)
        })
        
        ;; Mark transfer as approved
        (map-set pending-transfers transfer-id (merge transfer-data {approved: true}))
        
        (ok true)
    )
)

;; Create licensing agreement
(define-public (create-license
    (track-id uint)
    (licensee principal)
    (license-type (string-ascii 50))
    (duration uint)
    (fee uint)
    (territory (string-ascii 50))
)
    (let (
        (track-data (unwrap! (map-get? tracks track-id) ERR_TRACK_NOT_FOUND))
    )
        (asserts! (is-eq tx-sender (get artist track-data)) ERR_NOT_OWNER)
        
        ;; Process license fee
        (if (> fee u0)
            (try! (stx-transfer? fee licensee tx-sender))
            true
        )
        
        (map-set licenses {track-id: track-id, licensee: licensee} {
            license-type: license-type,
            duration: duration,
            fee: fee,
            territory: territory,
            start-block: block-height,
            end-block: (+ block-height duration),
            active: true
        })
        
        (ok true)
    )
)

;; File dispute
(define-public (file-dispute
    (track-id uint)
    (respondent principal)
    (description (string-ascii 500))
    (escrow-amount uint)
)
    (let (
        (dispute-id (var-get next-dispute-id))
    )
        (asserts! (is-some (map-get? tracks track-id)) ERR_TRACK_NOT_FOUND)
        (asserts! (> escrow-amount u0) ERR_INVALID_AMOUNT)
        
        ;; Lock escrow funds
        (try! (stx-transfer? escrow-amount tx-sender (as-contract tx-sender)))
        
        (map-set disputes dispute-id {
            track-id: track-id,
            claimant: tx-sender,
            respondent: respondent,
            description: description,
            status: "pending",
            creation-date: block-height,
            resolution-date: none,
            escrow-amount: escrow-amount
        })
        
        (var-set next-dispute-id (+ dispute-id u1))
        (ok dispute-id)
    )
)

;; Resolve dispute (admin only)
(define-public (resolve-dispute
    (dispute-id uint)
    (winner principal)
    (resolution (string-ascii 500))
)
    (let (
        (dispute-data (unwrap! (map-get? disputes dispute-id) ERR_DISPUTE_ACTIVE))
    )
        (asserts! (is-contract-owner) ERR_UNAUTHORIZED)
        (asserts! (is-eq (get status dispute-data) "pending") ERR_DISPUTE_ACTIVE)
        
        ;; Release escrow to winner
        (try! (stx-transfer? (get escrow-amount dispute-data) (as-contract tx-sender) winner))
        
        ;; Update dispute status
        (map-set disputes dispute-id
            (merge dispute-data {
                status: "resolved",
                resolution-date: (some block-height)
            })
        )
        
        (ok true)
    )
)

;; Read-only functions
(define-read-only (get-artist (artist principal))
    (map-get? artists artist)
)

(define-read-only (get-track (track-id uint))
    (map-get? tracks track-id)
)

(define-read-only (get-album (album-id uint))
    (map-get? albums album-id)
)

(define-read-only (get-track-collaborator (track-id uint) (collaborator principal))
    (map-get? track-collaborators {track-id: track-id, collaborator: collaborator})
)

(define-read-only (get-revenue-stream (track-id uint) (stream-id uint))
    (map-get? revenue-streams {track-id: track-id, stream-id: stream-id})
)

(define-read-only (get-payment-history (recipient principal) (payment-id uint))
    (map-get? royalty-payments {recipient: recipient, payment-id: payment-id})
)

(define-read-only (get-ownership-history (track-id uint) (transfer-id uint))
    (map-get? ownership-history {track-id: track-id, transfer-id: transfer-id})
)

(define-read-only (get-pending-transfer (transfer-id uint))
    (map-get? pending-transfers transfer-id)
)

(define-read-only (get-license (track-id uint) (licensee principal))
    (map-get? licenses {track-id: track-id, licensee: licensee})
)

(define-read-only (get-dispute (dispute-id uint))
    (map-get? disputes dispute-id)
)

(define-read-only (get-platform-stats)
    {
        total-artists: (var-get total-artists),
        total-tracks: (var-get total-tracks),
        total-revenue-distributed: (var-get total-revenue-distributed),
        platform-earnings: (var-get total-platform-earnings),
        next-track-id: (var-get next-track-id),
        next-album-id: (var-get next-album-id)
    }
)

(define-read-only (calculate-royalty-split (track-id uint) (total-revenue uint))
    (match (map-get? tracks track-id)
        track-data
            (let (
                (platform-fee (calculate-platform-fee total-revenue))
                (distributable (- total-revenue platform-fee))
            )
                (ok {
                    total-revenue: total-revenue,
                    platform-fee: platform-fee,
                    distributable-amount: distributable,
                    artist-share: distributable ;; Simplified - would include collaborator calculations
                })
            )
        ERR_TRACK_NOT_FOUND
    )
)


;; title: music-royalty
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

