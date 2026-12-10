import Foundation

/// 블록 위에 블록을 놓아 묶기 전 모습 (되돌리기용) — 그날 묶음과 블록 전부
struct TimeBlockMergeRecord {
    let day: Date
    let bundles: [TodoBundleSnapshot]
    let blocks: [TimeBlockSnapshot]
}
