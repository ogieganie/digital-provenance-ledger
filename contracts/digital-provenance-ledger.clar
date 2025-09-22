;; Digital Provenance Ledger Smart Contract - Immutable Asset Registry System

;; ========================================
;; CORE SYSTEM CONSTANTS AND STATUS CODES
;; ========================================

;; Primary system administrator established during contract deployment
(define-constant LEDGER-SOVEREIGN tx-sender)

;; Comprehensive error response definitions for system integrity

(define-constant FAILURE-UNAUTHORIZED-ACCESS (err u305)) 
(define-constant FAILURE-INVALID-TARGET-ADDRESS (err u306))  
(define-constant FAILURE-ASSET-NOT-FOUND (err u301))
(define-constant FAILURE-ASSET-ALREADY-EXISTS (err u302))  
(define-constant FAILURE-INVALID-NAMING-CONVENTION (err u303)) 
(define-constant FAILURE-MEASUREMENT-OUT-OF-BOUNDS (err u304)) 
(define-constant FAILURE-ADMINISTRATIVE-PRIVILEGES-REQUIRED (err u307))    
(define-constant FAILURE-ACCESS-RIGHTS-DENIED (err u308))  

;; ========================================
;; DATA PERSISTENCE AND STORAGE ARCHITECTURE
;; ========================================

;; Sequential identifier tracking for digital assets in the ledger
(define-data-var digital-asset-sequence-tracker uint u0)

;; Core registry mapping for comprehensive asset information storage
(define-map digital-assets-repository
  { asset-identifier: uint }
  {
    designation: (string-ascii 64),             ;; Formal asset designation
    custodian: principal,                       ;; Current asset custodian
    scale-measurement: uint,                    ;; Digital asset scale properties
    genesis-block: uint,                        ;; Initial registration block height
    comprehensive-details: (string-ascii 128), ;; Extended asset documentation
    classification-tags: (list 10 (string-ascii 32)) ;; Asset taxonomy labels
  }
)

;; Access control matrix governing asset interaction permissions
(define-map access-control-registry
  { asset-identifier: uint, requesting-entity: principal }
  { permission-granted: bool }
)

;; Comprehensive activity logging system for asset modifications
(define-map transaction-history-log
  { asset-identifier: uint, activity-sequence: uint }
  {
    modification-type: (string-ascii 32),
    executing-principal: principal,
    execution-block: uint,
    former-state: (string-ascii 128),
    updated-state: (string-ascii 128)
  }
)

;; Sequential counter for transaction history entries
(define-data-var activity-log-sequence uint u0)

;; ========================================
;; INTERNAL VALIDATION AND UTILITY MECHANISMS
;; ========================================

;; Validates the structural integrity of classification tag collections
(define-private (verify-tag-collection-validity (classification-tags (list 10 (string-ascii 32))))
  (and
    (> (len classification-tags) u0)                      ;; Minimum one tag required
    (<= (len classification-tags) u10)                    ;; Maximum ten tags allowed
    (is-eq (len (filter verify-individual-tag-format classification-tags)) (len classification-tags))
  )
)

;; Confirms existence of asset within the digital repository
(define-private (confirm-asset-existence (asset-identifier uint))
  (is-some (map-get? digital-assets-repository { asset-identifier: asset-identifier }))
)

;; Validates custodian ownership rights for specified asset
(define-private (authenticate-custodian-rights (asset-identifier uint) (custodian principal))
  (match (map-get? digital-assets-repository { asset-identifier: asset-identifier })
    asset-data (is-eq (get custodian asset-data) custodian)
    false
  )
)

;; Extracts scale measurement data from asset repository
(define-private (retrieve-scale-measurement (asset-identifier uint))
  (default-to u0 
    (get scale-measurement 
      (map-get? digital-assets-repository { asset-identifier: asset-identifier })
    )
  )
)

;; Validates individual classification tag formatting requirements
(define-private (verify-individual-tag-format (classification-tag (string-ascii 32)))
  (and 
    (> (len classification-tag) u0)       ;; Non-empty tag requirement
    (< (len classification-tag) u33)      ;; Maximum length constraint
  )
)

;; Generic text boundary validation utility function
(define-private (enforce-text-length-constraints (input-text (string-ascii 64)) (minimum-length uint) (maximum-length uint))
  (and 
    (>= (len input-text) minimum-length)
    (<= (len input-text) maximum-length)
  )
)

;; Incremental counter advancement with return of previous state
(define-private (increment-asset-sequence-counter)
  (let ((previous-sequence-value (var-get digital-asset-sequence-tracker)))
    (var-set digital-asset-sequence-tracker (+ previous-sequence-value u1))
    (ok previous-sequence-value)
  )
)

;; Individual permission processing for batch operations
(define-private (execute-permission-modification (target-entity principal) (operation-context { asset-identifier: uint, permission-grant: bool, processed-count: uint }))
  (let
    (
      (target-asset (get asset-identifier operation-context))
      (grant-permission (get permission-grant operation-context))
    )
    (if grant-permission
      ;; Permission granting operation
      (begin
        (map-set access-control-registry
          { asset-identifier: target-asset, requesting-entity: target-entity }
          { permission-granted: true }
        )
        (merge operation-context { processed-count: (+ (get processed-count operation-context) u1) })
      )
      ;; Permission revocation operation
      (begin
        (map-delete access-control-registry { asset-identifier: target-asset, requesting-entity: target-entity })
        (merge operation-context { processed-count: (+ (get processed-count operation-context) u1) })
      )
    )
  )
)

;; ========================================
;; PRIMARY INTERFACE FUNCTIONS FOR EXTERNAL INTERACTION
;; ========================================

;; Initial asset registration with comprehensive metadata capture
(define-public (establish-digital-asset-record (designation (string-ascii 64)) (scale-measurement uint) (comprehensive-details (string-ascii 128)) (classification-tags (list 10 (string-ascii 32))))
  (let
    (
      (next-asset-identifier (+ (var-get digital-asset-sequence-tracker) u1))
    )
    ;; Comprehensive input validation suite
    (asserts! (and (> (len designation) u0) (< (len designation) u65)) FAILURE-INVALID-NAMING-CONVENTION)
    (asserts! (and (> scale-measurement u0) (< scale-measurement u1000000000)) FAILURE-MEASUREMENT-OUT-OF-BOUNDS)
    (asserts! (and (> (len comprehensive-details) u0) (< (len comprehensive-details) u129)) FAILURE-INVALID-NAMING-CONVENTION)
    (asserts! (verify-tag-collection-validity classification-tags) FAILURE-INVALID-NAMING-CONVENTION)

    ;; Repository entry creation with complete metadata
    (map-insert digital-assets-repository
      { asset-identifier: next-asset-identifier }
      {
        designation: designation,
        custodian: tx-sender,
        scale-measurement: scale-measurement,
        genesis-block: block-height,
        comprehensive-details: comprehensive-details,
        classification-tags: classification-tags
      }
    )

    ;; Initial access permission establishment for asset originator
    (map-insert access-control-registry
      { asset-identifier: next-asset-identifier, requesting-entity: tx-sender }
      { permission-granted: true }
    )

    ;; Sequence counter advancement and identifier return
    (var-set digital-asset-sequence-tracker next-asset-identifier)
    (ok next-asset-identifier)
  )
)

;; Comprehensive asset metadata modification with authentication
(define-public (update-asset-properties (asset-identifier uint) (revised-designation (string-ascii 64)) (revised-scale-measurement uint) (revised-comprehensive-details (string-ascii 128)) (revised-classification-tags (list 10 (string-ascii 32))))
  (let
    (
      (existing-asset-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
    )
    ;; Multi-layer validation and authentication checks
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (is-eq (get custodian existing-asset-data) tx-sender) FAILURE-UNAUTHORIZED-ACCESS)
    (asserts! (and (> (len revised-designation) u0) (< (len revised-designation) u65)) FAILURE-INVALID-NAMING-CONVENTION)
    (asserts! (and (> revised-scale-measurement u0) (< revised-scale-measurement u1000000000)) FAILURE-MEASUREMENT-OUT-OF-BOUNDS)
    (asserts! (and (> (len revised-comprehensive-details) u0) (< (len revised-comprehensive-details) u129)) FAILURE-INVALID-NAMING-CONVENTION)
    (asserts! (verify-tag-collection-validity revised-classification-tags) FAILURE-INVALID-NAMING-CONVENTION)

    ;; Repository update with merged asset properties
    (map-set digital-assets-repository
      { asset-identifier: asset-identifier }
      (merge existing-asset-data { 
        designation: revised-designation, 
        scale-measurement: revised-scale-measurement, 
        comprehensive-details: revised-comprehensive-details, 
        classification-tags: revised-classification-tags 
      })
    )
    (ok true)
  )
)

;; Asset removal from digital repository with security validation
(define-public (deregister-digital-asset (asset-identifier uint))
  (let
    (
      (target-asset-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
    )
    ;; Authentication and existence verification
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (is-eq (get custodian target-asset-data) tx-sender) FAILURE-UNAUTHORIZED-ACCESS)

    ;; Repository entry elimination
    (map-delete digital-assets-repository { asset-identifier: asset-identifier })
    (ok true)
  )
)

;; Asset custodianship transfer with comprehensive validation
(define-public (execute-custodian-transfer (asset-identifier uint) (successor-custodian principal))
  (let
    (
      (current-asset-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
    )
    ;; Security and existence validation protocols
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (is-eq (get custodian current-asset-data) tx-sender) FAILURE-UNAUTHORIZED-ACCESS)

    ;; Custodianship record modification
    (map-set digital-assets-repository
      { asset-identifier: asset-identifier }
      (merge current-asset-data { custodian: successor-custodian })
    )
    (ok true)
  )
)

;; Multi-factor asset authenticity verification system
(define-public (execute-comprehensive-authenticity-check (asset-identifier uint) (anticipated-custodian principal) (anticipated-scale-measurement uint))
  (let
    (
      (asset-verification-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
      (verified-custodian (get custodian asset-verification-data))
      (verified-scale-measurement (get scale-measurement asset-verification-data))
      (original-genesis-block (get genesis-block asset-verification-data))
      (access-verification (is-some (map-get? access-control-registry { asset-identifier: asset-identifier, requesting-entity: tx-sender })))
    )
    ;; Multi-layered authenticity verification process
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (or access-verification (is-eq tx-sender verified-custodian)) FAILURE-ACCESS-RIGHTS-DENIED)
    (asserts! (is-eq verified-custodian anticipated-custodian) FAILURE-UNAUTHORIZED-ACCESS)
    (asserts! (is-eq verified-scale-measurement anticipated-scale-measurement) FAILURE-MEASUREMENT-OUT-OF-BOUNDS)
    (asserts! (> original-genesis-block u0) FAILURE-ASSET-NOT-FOUND)

    ;; Comprehensive verification result with temporal proof
    (ok {
      authenticity-confirmed: true,
      original-genesis-block: original-genesis-block,
      verification-block: block-height,
      temporal-span: (- block-height original-genesis-block)
    })
  )
)

;; Individual access permission establishment for asset interaction
(define-public (establish-access-authorization (asset-identifier uint) (authorized-entity principal))
  (let
    (
      (target-asset-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
      (preexisting-authorization (map-get? access-control-registry { asset-identifier: asset-identifier, requesting-entity: authorized-entity }))
    )
    ;; Authorization establishment validation checks
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (is-eq (get custodian target-asset-data) tx-sender) FAILURE-UNAUTHORIZED-ACCESS)
    (asserts! (not (is-eq authorized-entity tx-sender)) FAILURE-INVALID-TARGET-ADDRESS)
    (asserts! (is-none preexisting-authorization) FAILURE-ASSET-ALREADY-EXISTS)

    ;; Access permission registry insertion
    (map-insert access-control-registry
      { asset-identifier: asset-identifier, requesting-entity: authorized-entity }
      { permission-granted: true }
    )
    (ok true)
  )
)

;; Batch permission management for multiple entities simultaneously
(define-public (execute-bulk-permission-operations (asset-identifier uint) (target-entities (list 20 principal)) (permission-grant bool))
  (let
    (
      (asset-authorization-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
    )
    ;; Bulk operation validation requirements
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (is-eq (get custodian asset-authorization-data) tx-sender) FAILURE-UNAUTHORIZED-ACCESS)
    (asserts! (> (len target-entities) u0) FAILURE-INVALID-TARGET-ADDRESS)
    (asserts! (<= (len target-entities) u20) FAILURE-INVALID-TARGET-ADDRESS)

    ;; Batch permission processing execution
    (fold execute-permission-modification target-entities { asset-identifier: asset-identifier, permission-grant: permission-grant, processed-count: u0 })
    (ok true)
  )
)

;; Activity logging system for comprehensive asset modification tracking
(define-public (create-activity-log-entry (asset-identifier uint) (modification-type (string-ascii 32)) (former-state (string-ascii 128)) (updated-state (string-ascii 128)))
  (let
    (
      (target-asset-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
      (next-activity-sequence (+ (var-get activity-log-sequence) u1))
      (custodian-verification (is-eq tx-sender (get custodian target-asset-data)))
      (administrator-verification (is-eq tx-sender LEDGER-SOVEREIGN))
    )
    ;; Activity logging authorization validation
    (asserts! (confirm-asset-existence asset-identifier) FAILURE-ASSET-NOT-FOUND)
    (asserts! (or custodian-verification administrator-verification) FAILURE-UNAUTHORIZED-ACCESS)
    (asserts! (and (> (len modification-type) u0) (<= (len modification-type) u32)) FAILURE-INVALID-NAMING-CONVENTION)
    (asserts! (<= (len former-state) u128) FAILURE-INVALID-NAMING-CONVENTION)
    (asserts! (<= (len updated-state) u128) FAILURE-INVALID-NAMING-CONVENTION)

    ;; Transaction history log entry establishment
    (map-insert transaction-history-log
      { asset-identifier: asset-identifier, activity-sequence: next-activity-sequence }
      {
        modification-type: modification-type,
        executing-principal: tx-sender,
        execution-block: block-height,
        former-state: former-state,
        updated-state: updated-state
      }
    )

    ;; Activity sequence counter advancement
    (var-set activity-log-sequence next-activity-sequence)
    (ok next-activity-sequence)
  )
)

;; ========================================
;; READ-ONLY DATA ACCESS INTERFACE FUNCTIONS
;; ========================================

;; Asset comprehensive details retrieval with security validation
(define-public (retrieve-asset-comprehensive-details (asset-identifier uint))
  (let
    (
      (target-asset-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
    )
    (ok (get comprehensive-details target-asset-data))
  )
)

;; Access permission verification for specific entity-asset combinations
(define-public (confirm-entity-access-permissions (asset-identifier uint) (requesting-entity principal))
  (let
    (
      (access-record (map-get? access-control-registry { asset-identifier: asset-identifier, requesting-entity: requesting-entity }))
    )
    (ok (is-some access-record))
  )
)

;; Classification tag quantity calculation for asset taxonomy
(define-public (calculate-classification-tag-count (asset-identifier uint))
  (let
    (
      (asset-taxonomy-data (unwrap! (map-get? digital-assets-repository { asset-identifier: asset-identifier }) FAILURE-ASSET-NOT-FOUND))
    )
    (ok (len (get classification-tags asset-taxonomy-data)))
  )
)

;; Asset designation format validation utility
(define-public (validate-designation-formatting (designation (string-ascii 64)))
  (ok (and (> (len designation) u0) (<= (len designation) u64)))
)

;; Historical activity log retrieval by sequence identifier
(define-read-only (retrieve-historical-activity-entry (asset-identifier uint) (activity-sequence uint))
  (map-get? transaction-history-log { asset-identifier: asset-identifier, activity-sequence: activity-sequence })
)

