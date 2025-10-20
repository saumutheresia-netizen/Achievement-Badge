;; Achievement Badge NFT Smart Contract
;; A decentralized credentialing system that issues verifiable achievement badges as NFTs
;; Compliant with Open Badges 2.0 specification for educational credentials and skill verification
;; Enables organizations to mint, transfer, and verify digital badges on the blockchain

(define-non-fungible-token achievement-badge uint)

;; Error codes for contract operations
(define-constant ERR-UNAUTHORIZED-ACCESS (err u100))
(define-constant ERR-BADGE-DOES-NOT-EXIST (err u101))
(define-constant ERR-DUPLICATE-BADGE-MINT (err u102))
(define-constant ERR-INVALID-ISSUER-CREDENTIALS (err u103))
(define-constant ERR-MISSING-REQUIRED-METADATA (err u104))
(define-constant ERR-INVALID-PRINCIPAL (err u105))
(define-constant ERR-INVALID-RECIPIENT (err u106))

;; Core contract configuration
(define-constant contract-deployer tx-sender)
(define-data-var next-badge-id uint u0)

;; Temporary storage for badge ID during removal operation
(define-data-var badge-id-to-remove uint u0)

;; Open Badges 2.0 compliant metadata structure
;; Stores comprehensive information about each achievement badge
(define-map badge-metadata-registry
    uint
    {
        name: (string-ascii 64),
        description: (string-ascii 256),
        image: (string-ascii 256),
        criteria: (string-ascii 256),
        issuer-name: (string-ascii 64),
        issuer-url: (string-ascii 256),
        tags: (list 10 (string-ascii 32)),
        skill-level: (string-ascii 16),
        expires-on: (optional uint)
    }
)

;; Tracks issuance details and evidence for each badge
;; Links badges to their recipients with cryptographic verification
(define-map badge-issuance-records
    uint
    {
        recipient: principal,
        earned-on: uint,
        evidence-url: (optional (string-ascii 256)),
        verification-hash: (string-ascii 64)
    }
)

;; Access control list for badge issuers
;; Only authorized principals can mint new badges
(define-map verified-badge-issuers principal bool)

;; Index of all badges earned by each recipient
;; Enables efficient querying of user achievements
(define-map user-badge-collection principal (list 100 uint))

;; Initialize contract deployer as the first authorized issuer
(map-set verified-badge-issuers contract-deployer true)

;; Grant issuer privileges to a new principal
;; Only the contract deployer can authorize new issuers
(define-public (grant-issuer-privileges (new-issuer principal))
    (begin
        (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq new-issuer contract-deployer)) ERR-INVALID-PRINCIPAL)
        (asserts! (is-standard new-issuer) ERR-INVALID-PRINCIPAL)
        (ok (map-set verified-badge-issuers new-issuer true))
    )
)

;; Revoke issuer privileges from a principal
;; Only the contract deployer can revoke issuer status
(define-public (revoke-issuer-privileges (issuer-to-revoke principal))
    (begin
        (asserts! (is-eq tx-sender contract-deployer) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (not (is-eq issuer-to-revoke contract-deployer)) ERR-INVALID-PRINCIPAL)
        (asserts! (is-standard issuer-to-revoke) ERR-INVALID-PRINCIPAL)
        (ok (map-set verified-badge-issuers issuer-to-revoke false))
    )
)

;; Issue a new achievement badge NFT
;; Creates a verifiable credential as an NFT with comprehensive metadata
;; Requires caller to be an authorized issuer
(define-public (issue-achievement-badge 
    (badge-recipient principal)
    (badge-name (string-ascii 64))
    (badge-description (string-ascii 256))
    (badge-image-uri (string-ascii 256))
    (achievement-criteria (string-ascii 256))
    (issuing-organization (string-ascii 64))
    (issuer-website (string-ascii 256))
    (skill-tags (list 10 (string-ascii 32)))
    (proficiency-level (string-ascii 16))
    (expiration-timestamp (optional uint))
    (supporting-evidence-url (optional (string-ascii 256)))
    (cryptographic-verification-hash (string-ascii 64))
)
    (let 
        (
            (new-badge-id (+ (var-get next-badge-id) u1))
        )
        ;; Authorization and validation checks
        (asserts! (default-to false (map-get? verified-badge-issuers tx-sender)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-standard badge-recipient) ERR-INVALID-RECIPIENT)
        (asserts! (> (len badge-name) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len badge-description) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len badge-image-uri) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len achievement-criteria) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len issuing-organization) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len issuer-website) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len proficiency-level) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (> (len cryptographic-verification-hash) u0) ERR-MISSING-REQUIRED-METADATA)
        ;; Validate skill-tags list is not empty and contains valid entries
        (asserts! (> (len skill-tags) u0) ERR-MISSING-REQUIRED-METADATA)
        (asserts! (validate-skill-tags skill-tags) ERR-MISSING-REQUIRED-METADATA)
        ;; Validate expiration timestamp is in the future if provided
        (asserts! (validate-expiration-timestamp expiration-timestamp) ERR-MISSING-REQUIRED-METADATA)
        ;; Validate evidence URL has content if provided
        (asserts! (validate-optional-url supporting-evidence-url) ERR-MISSING-REQUIRED-METADATA)
        
        (try! (nft-mint? achievement-badge new-badge-id badge-recipient))
        
        (map-set badge-metadata-registry new-badge-id {
            name: badge-name,
            description: badge-description,
            image: badge-image-uri,
            criteria: achievement-criteria,
            issuer-name: issuing-organization,
            issuer-url: issuer-website,
            tags: skill-tags,
            skill-level: proficiency-level,
            expires-on: expiration-timestamp
        })
        
        (map-set badge-issuance-records new-badge-id {
            recipient: badge-recipient,
            earned-on: stacks-block-height,
            evidence-url: supporting-evidence-url,
            verification-hash: cryptographic-verification-hash
        })
        
        (let 
            (
                (existing-badges (default-to (list) (map-get? user-badge-collection badge-recipient)))
            )
            (map-set user-badge-collection badge-recipient 
                (unwrap-panic (as-max-len? (append existing-badges new-badge-id) u100)))
        )
        
        (var-set next-badge-id new-badge-id)
        (ok new-badge-id)
    )
)

;; Transfer badge ownership to another principal
;; Only the current badge holder can initiate transfers
;; Updates all relevant tracking structures
(define-public (transfer-badge-ownership (badge-identifier uint) (current-owner principal) (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender current-owner) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-standard new-owner) ERR-INVALID-RECIPIENT)
        (asserts! (not (is-eq current-owner new-owner)) ERR-INVALID-RECIPIENT)
        (asserts! (is-eq (some current-owner) (nft-get-owner? achievement-badge badge-identifier)) ERR-UNAUTHORIZED-ACCESS)
        (asserts! (is-some (map-get? badge-issuance-records badge-identifier)) ERR-BADGE-DOES-NOT-EXIST)
        
        (try! (nft-transfer? achievement-badge badge-identifier current-owner new-owner))
        
        (let ((issuance-record (unwrap-panic (map-get? badge-issuance-records badge-identifier))))
            (map-set badge-issuance-records badge-identifier (merge issuance-record { recipient: new-owner }))
        )
        
        (let 
            (
                (updated-sender-badges (remove-badge-from-collection 
                    (default-to (list) (map-get? user-badge-collection current-owner)) 
                    badge-identifier))
                (current-recipient-badges (default-to (list) (map-get? user-badge-collection new-owner)))
            )
            (map-set user-badge-collection current-owner updated-sender-badges)
            (map-set user-badge-collection new-owner 
                (unwrap-panic (as-max-len? (append current-recipient-badges badge-identifier) u100)))
        )
        
        (ok true)
    )
)

;; Retrieve the complete metadata for a specific badge
(define-read-only (get-badge-metadata (badge-identifier uint))
    (map-get? badge-metadata-registry badge-identifier)
)

;; Retrieve the issuance record for a specific badge
(define-read-only (get-badge-issuance-details (badge-identifier uint))
    (map-get? badge-issuance-records badge-identifier)
)

;; Get the current owner of a badge NFT
(define-read-only (get-current-badge-holder (badge-identifier uint))
    (nft-get-owner? achievement-badge badge-identifier)
)

;; Retrieve all badges earned by a specific user
(define-read-only (get-user-badge-collection (user-principal principal))
    (map-get? user-badge-collection user-principal)
)

;; Check if a principal has issuer authorization
(define-read-only (check-issuer-authorization (principal-to-check principal))
    (default-to false (map-get? verified-badge-issuers principal-to-check))
)

;; Get the total number of badges issued
(define-read-only (get-total-badges-issued)
    (var-get next-badge-id)
)

;; Retrieve comprehensive information about a badge
;; Returns metadata, issuance details, and current ownership
(define-read-only (get-complete-badge-information (badge-identifier uint))
    (let 
        (
            (badge-metadata (map-get? badge-metadata-registry badge-identifier))
            (issuance-details (map-get? badge-issuance-records badge-identifier))
            (current-holder (nft-get-owner? achievement-badge badge-identifier))
        )
        {
            metadata: badge-metadata,
            recipient-info: issuance-details,
            current-owner: current-holder
        }
    )
)

;; Remove a specific badge from a user's collection list
;; Used during badge transfers to maintain accurate indexing
;; FIXED: Now properly removes only the target badge using fold
(define-private (remove-badge-from-collection (badge-list (list 100 uint)) (badge-to-remove uint))
    (begin
        (var-set badge-id-to-remove badge-to-remove)
        (fold remove-badge-folder badge-list (list))
    )
)

;; Helper function to build a new list excluding the target badge
;; Accumulates badges that don't match the target ID stored in badge-id-to-remove
(define-private (remove-badge-folder (current-badge-id uint) (accumulated-list (list 100 uint)))
    (if (is-eq current-badge-id (var-get badge-id-to-remove))
        accumulated-list
        (unwrap-panic (as-max-len? (append accumulated-list current-badge-id) u100))
    )
)

;; Validate that a skill tag has content
(define-private (validate-single-tag (tag (string-ascii 32)))
    (> (len tag) u0)
)

;; Validate that all skill tags in the list have content
;; Uses fold to check each tag is non-empty
(define-private (validate-skill-tags (tags (list 10 (string-ascii 32))))
    (fold check-tag-validity tags true)
)

;; Helper for fold to validate each tag
(define-private (check-tag-validity (tag (string-ascii 32)) (all-valid bool))
    (and all-valid (> (len tag) u0))
)

;; Validate expiration timestamp is in the future if provided
;; Returns true if none (no expiration) or if timestamp is after current block
(define-private (validate-expiration-timestamp (expiration (optional uint)))
    (match expiration
        timestamp (> timestamp stacks-block-height)
        true
    )
)

;; Validate optional URL has content if provided
;; Returns true if none or if URL is non-empty
(define-private (validate-optional-url (url (optional (string-ascii 256))))
    (match url
        url-value (> (len url-value) u0)
        true
    )
)

;; Validate that required Open Badges metadata fields are present
;; Ensures compliance with Open Badges 2.0 specification
(define-private (validate-required-badge-fields 
    (badge-name (string-ascii 64))
    (badge-description (string-ascii 256))
    (achievement-criteria (string-ascii 256))
    (issuing-organization (string-ascii 64))
)
    (and 
        (> (len badge-name) u0)
        (> (len badge-description) u0)
        (> (len achievement-criteria) u0)
        (> (len issuing-organization) u0)
    )
)