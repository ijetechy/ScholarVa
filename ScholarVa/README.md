# ScholarVault - Digital Archive Preservation Funding

## 📚 Overview

ScholarVault is a blockchain-based crowdfunding platform for digital knowledge preservation. The smart contract enables archivist leads to secure patronage for digitizing and preserving important collections while patrons support long-term cultural and academic heritage conservation.

## 🎯 Key Features

- **Decentralized Preservation**: Community-funded digital archival projects
- **Volume Digitization Tracking**: Progressive collection processing verification
- **Preservation Windows**: Time-sensitive archival deadlines for urgent collections
- **Patron Protection**: Automatic refunds for corrupted or incomplete archives
- **Transparent Cataloging**: All preservation activities recorded on-chain
- **Progressive Endowment**: Funds released as volumes are digitized

## 🔄 How It Works

### For Archivist Leads (Preservation Coordinators)

1. **Establish Archive**: Create digitization project with endowment requirements
2. **Accept Patronage**: Receive funding from preservation supporters
3. **Digitize Volumes**: Mark collection items as digitized and preserved
4. **Unlock Endowment**: Access funds progressively as volumes are completed

### For Patrons (Cultural Supporters)

1. **Find Archives**: Browse active digital preservation initiatives
2. **Extend Patronage**: Contribute STX tokens to preserve knowledge
3. **Monitor Progress**: Track volume digitization completion
4. **Withdraw Patronage**: Recover contributions from corrupted archives

## 📖 Smart Contract Functions

### Public Functions

#### `establish-archive`
Creates a new digital preservation initiative.

```clarity
(establish-archive (endowment-required uint) (collection-volumes uint) (preservation-window uint))
```

**Parameters:**
- `endowment-required`: Total STX tokens needed (must be > 0)
- `collection-volumes`: Number of items to digitize (1-10)
- `preservation-window`: Deadline in blocks (max 52,560 blocks ≈ 1 year)

**Returns:** `(ok archive-id)` on success

**Example:**
```clarity
;; Establish rare manuscript archive: 100,000 STX, 8 volumes, 25,000 blocks
(establish-archive u100000 u8 u25000)
```

---

#### `extend-patronage`
Contribute funds to support digital preservation.

```clarity
(extend-patronage (archive-id uint) (patronage uint))
```

**Parameters:**
- `archive-id`: ID of the archive to support
- `patronage`: Amount of STX to contribute (must be > 0)

**Returns:** `(ok true)` if patronage accepted, `(ok false)` if endowment reached

**Requirements:**
- Archive must be in CATALOGING state
- Archive must not be outdated
- Patronage must be > 0

---

#### `digitize-volume`
Mark a collection volume as digitized (Archivist Lead only).

```clarity
(digitize-volume (archive-id uint))
```

**Parameters:**
- `archive-id`: ID of the archive

**Returns:** `(ok true)` on successful volume digitization

**Requirements:**
- Caller must be archivist lead
- Archive must be in CATALOGING state
- Archive must not be outdated
- Volumes remaining to digitize

---

#### `unlock-preservation-endowment`
Withdraw funds after all volumes digitized (Archivist Lead only).

```clarity
(unlock-preservation-endowment (archive-id uint))
```

**Parameters:**
- `archive-id`: ID of the archive

**Returns:** `(ok true)` if funds transferred successfully

**Requirements:**
- Caller must be archivist lead
- Archive must be in PRESERVED state
- Endowment requirement must be met
- Archive must not be outdated

---

#### `withdraw-patronage`
Reclaim contribution from corrupted or outdated archive (Patron only).

```clarity
(withdraw-patronage (archive-id uint))
```

**Parameters:**
- `archive-id`: ID of the archive

**Returns:** `(ok true)` if refund processed successfully

**Requirements:**
- Archive must be in CATALOGING state
- Archive failed to complete volumes OR became outdated

---

### Read-Only Functions

Query archive and patronage data:

```clarity
;; Get archive details
(map-get? digital-archives archive-id)

;; Get patron contribution
(map-get? patron-contributions {archive-id: u1, patron: 'SP123...})
```

## 📊 Archival States

| State | Value | Description |
|-------|-------|-------------|
| `ARCHIVAL-CATALOGING` | u1 | Active digitization phase, volumes being processed |
| `ARCHIVAL-PRESERVED` | u2 | All volumes digitized, collection fully preserved |
| `ARCHIVAL-CORRUPTED` | u3 | Archive failed or was abandoned |
| `ARCHIVAL-OUTDATED` | u4 | Preservation window expired |

## ⚠️ Error Codes

| Error | Code | Description |
|-------|------|-------------|
| `ERR_ARCHIVE_NOT_FOUND` | u400 | Archive ID does not exist |
| `ERR_ENDOWMENT_SATURATED` | u401 | Archive has reached endowment requirement |
| `ERR_ARCHIVE_CORRUPTED` | u402 | Archive failed or was corrupted |
| `ERR_NOT_ARCHIVIST_LEAD` | u403 | Caller is not the archivist lead |
| `ERR_VOLUMES_INCOMPLETE` | u404 | Not all volumes digitized |
| `ERR_INVALID_ENDOWMENT` | u405 | Endowment must be > 0 |
| `ERR_INVALID_VOLUMES` | u406 | Volumes must be 1-10 |
| `ERR_INVALID_PATRONAGE` | u407 | Patronage must be > 0 |
| `ERR_INVALID_ARCHIVE_ID` | u408 | Archive ID is invalid |
| `ERR_INVALID_ARCHIVAL` | u409 | Operation not allowed in current state |
| `ERR_ARCHIVE_OUTDATED` | u410 | Archive preservation window has expired |
| `ERR_INVALID_PRESERVATION_WINDOW` | u411 | Window must be 1-52,560 blocks |

## 💡 Usage Examples

### Example 1: Successful Archive Preservation

```clarity
;; 1. Archivist establishes medieval manuscript archive
(contract-call? .scholarVault establish-archive u75000 u6 u20000)
;; Returns: (ok u0) - Archive ID is 0

;; 2. Patrons extend patronage
(contract-call? .scholarVault extend-patronage u0 u25000)
(contract-call? .scholarVault extend-patronage u0 u30000)
(contract-call? .scholarVault extend-patronage u0 u20000)
;; Total: 75,000 STX patronage

;; 3. Archivist digitizes volumes
(contract-call? .scholarVault digitize-volume u0)  ;; Volume 1: Illuminated texts
(contract-call? .scholarVault digitize-volume u0)  ;; Volume 2: Historical records
(contract-call? .scholarVault digitize-volume u0)  ;; Volume 3: Musical notation
(contract-call? .scholarVault digitize-volume u0)  ;; Volume 4: Scientific treatises
(contract-call? .scholarVault digitize-volume u0)  ;; Volume 5: Religious texts
(contract-call? .scholarVault digitize-volume u0)  ;; Volume 6: Poetry collection
;; All volumes digitized - state becomes PRESERVED

;; 4. Archivist unlocks endowment
(contract-call? .scholarVault unlock-preservation-endowment u0)
;; Funds transferred to archivist lead
```

### Example 2: Outdated Archive with Refund

```clarity
;; 1. Establish endangered language documentation archive
(contract-call? .scholarVault establish-archive u50000 u7 u15000)
;; Returns: (ok u1)

;; 2. Partial patronage received
(contract-call? .scholarVault extend-patronage u1 u20000)

;; 3. Only 3 volumes digitized
(contract-call? .scholarVault digitize-volume u1)
(contract-call? .scholarVault digitize-volume u1)
(contract-call? .scholarVault digitize-volume u1)

;; 4. Preservation window expires (block-height > preservation-cutoff)

;; 5. Patron withdraws patronage
(contract-call? .scholarVault withdraw-patronage u1)
;; Returns: (ok true) - 20,000 STX refunded
```

### Example 3: Multi-Collection Preservation Network

```clarity
;; Historical newspaper archive
(contract-call? .scholarVault establish-archive u40000 u5 u18000)

;; Indigenous oral history recordings
(contract-call? .scholarVault establish-archive u60000 u8 u22000)

;; Early photography collection
(contract-call? .scholarVault establish-archive u35000 u4 u15000)

;; Patrons support multiple archives
(contract-call? .scholarVault extend-patronage u2 u15000)
(contract-call? .scholarVault extend-patronage u3 u20000)
(contract-call? .scholarVault extend-patronage u4 u12000)
```

## 🔒 Security Features

### Input Validation
- Endowment requirements must be positive
- Volume counts limited to 1-10 items
- Preservation windows capped at reasonable duration
- Archive IDs validated against counter

### Authorization
- Only archivist leads can digitize volumes
- Only archivist leads can unlock endowments
- Only patrons can withdraw their specific contributions

### State Management
- Archival state transitions enforced logically
- Outdated checks prevent operations on expired archives
- Volume completion verified before endowment unlock

### Fund Safety
- Atomic STX transfers using `try!`
- Refunds only for corrupted/outdated archives
- Proportional fund release based on volume digitization

## 🧪 Testing

### Unit Tests

```clarity
;; Test archive establishment
(define-public (test-establish-archive)
  (let ((result (contract-call? .scholarVault establish-archive u50000 u5 u20000)))
    (asserts! (is-ok result) (err "Establishment failed"))
    (ok true)))

;; Test patronage
(define-public (test-extend-patronage)
  (begin
    (contract-call? .scholarVault establish-archive u50000 u5 u20000)
    (let ((result (contract-call? .scholarVault extend-patronage u0 u20000)))
      (asserts! (is-ok result) (err "Patronage failed"))
      (ok true))))

;; Test volume digitization
(define-public (test-digitize-volume)
  (begin
    (contract-call? .scholarVault establish-archive u50000 u5 u20000)
    (let ((result (contract-call? .scholarVault digitize-volume u0)))
      (asserts! (is-ok result) (err "Digitization failed"))
      (ok true))))
```

### Integration Scenarios

1. **Full Preservation**: Establish → Fund → Digitize All → Unlock
2. **Partial Digitization**: Establish → Partial Fund → Expire → Refund
3. **Multi-Archive**: Multiple concurrent preservation projects
4. **Edge Cases**: Exact endowment amounts, final volume digitization

## 🚀 Deployment

### Prerequisites
- Stacks blockchain infrastructure
- Clarity development environment
- STX tokens for deployment

### Deployment Steps

1. **Local Testing**
```bash
clarinet console
```

2. **Testnet Deployment**
```bash
clarinet contract deploy scholarVault --testnet
```

3. **Function Verification**
```bash
clarinet contract call scholarVault establish-archive u100000 u7 u25000 --testnet
```

4. **Integration Testing**
- Create test archives
- Execute test patronage
- Verify digitization system
- Confirm refund mechanism

5. **Mainnet Deployment**
```bash
clarinet contract deploy scholarVault --mainnet
```

## 📖 Archive Categories

### Collection Types

- **Historical Documents**: Letters, manuscripts, government records
- **Oral Histories**: Audio recordings, interviews, testimonials
- **Photographs**: Historical images, family archives, cultural documentation
- **Maps & Charts**: Cartographic materials, navigational documents
- **Newspapers & Periodicals**: Historical press, magazines, journals
- **Scientific Records**: Research data, laboratory notebooks, observations
- **Artistic Works**: Sketches, prints, artistic documentation
- **Cultural Artifacts**: Traditional knowledge, crafts, ceremonies

## 📈 Future Enhancements

- IPFS integration for decentralized storage
- NFT certificates for digitized volumes
- Multi-format support (audio, video, 3D scans)
- Metadata standards compliance
- Cross-archive search functionality
- Academic citation tracking
- Researcher access management
- Collaboration with institutions
- Quality assurance workflows
- Long-term storage cost calculation

## 🌐 Use Cases

### Real-World Applications

- **University Libraries**: Rare book digitization
- **Museums**: Collection documentation and access
- **Indigenous Communities**: Cultural heritage preservation
- **Historical Societies**: Local history archives
- **Family Archives**: Genealogical records preservation
- **Scientific Institutions**: Research data preservation
- **Arts Organizations**: Performance and exhibition documentation
- **Government Archives**: Public records digitization

## 📊 Impact Metrics

Track preservation success:
- Total archives funded
- Volumes digitized and preserved
- Patrons supporting preservation
- Cultural materials saved
- Research access enabled
- Educational resources created

## 🤝 Contributing

Contributions are welcome! Please ensure:
- Clarity coding standards followed
- Comprehensive test coverage
- Security considerations documented
- Documentation kept current
