# ShapeTrace HFM

**R138736: Technical Round**
A research-grade iOS shape tracing application with multimodal haptic, audio, and accessibility feedback — built as a potential instrument for studying motor skills and spatial awareness in blind and low-vision (BLV) users.

## 1. Summary

ShapeTrace HFM lets users trace geometric shapes on screen with their finger while receiving real-time multimodal feedback:

- **5 shapes**: Square, Circle, Triangle, Rectangle, Star
- **Haptic feedback**: CHHapticEngine with continuous intensity/sharpness that varies with tracing accuracy. Enhanced double-pulse haptic at shape vertices (corners) as spatial landmarks.
- **Audio feedback**: Real-time sine wave synthesis via AVAudioSourceNode. Pitch maps to finger Y position (sonification), amplitude increases when drifting off-path.
- **Research data logging**: Each trial records timestamped trace points, vertex hit events, and computes Fitts' Law metrics (mean absolute deviation, speed, air time, completion time, size consistency).
- **VoiceOver support**: Spoken vertex announcements during tracing, full trial summary on completion. DirectTouchContainer enables tracing with VoiceOver active.

### Screenshots

> **Note**: Add screenshots here before submission.
>
> ![Home Screen](screenshots/home.png)
> ![Result Screen](screenshots/result.png)
>
> To capture: run the app on your iPhone, take screenshots of (1) the shape selection grid and (2) a result screen after tracing.

## 2. Focus Areas

**Research-grade feedback engines over convenience APIs.** I chose `CHHapticEngine` with `CHHapticAdvancedPatternPlayer` over `UIImpactFeedbackGenerator` because research requires parametric control — mapping deviation to intensity and sharpness per-frame at 60Hz. `UIImpactFeedbackGenerator` only offers preset styles (light/medium/heavy), which cannot encode continuous data.

**Real-time audio synthesis over pre-recorded playback.** I used `AVAudioEngine` + `AVAudioSourceNode` to generate sine waves with a phase accumulator, rather than `AVAudioPlayer` with audio files. This enables real-time frequency modulation — the tone's pitch tracks the finger's Y position, providing spatial information through sonification. The `.measurement` audio session mode bypasses system audio processing for accurate frequency reproduction.

**Protocol-oriented architecture for testability.** Every service (haptic, audio, logging) has a protocol. The ViewModel depends on protocol abstractions, not concrete types. This enabled 40 unit tests using mock services — testing decision logic without hardware dependencies.

**Accessibility as a first-class concern.** Every interactive element has `.accessibilityLabel`, `.accessibilityHint`, and `.accessibilityValue`. The tracing canvas uses `UIAccessibilityTraits.allowsDirectInteraction` (via `UIViewRepresentable` bridge) to enable finger tracing with VoiceOver active. Real-time spoken announcements report vertex hits and a full trial summary on completion — making the research data output itself accessible, not just the UI.

## 3. Time Allocation

| Phase | Hours | Details |
|---|---|---|
| Architecture & planning | 1.0 | Protocol design, data models, build order |
| Geometry engine | 1.0 | PathSampler, GeometryEngine (deviation, progress, vertex detection) |
| Service implementations | 1.5 | CHHapticEngine lifecycle, AVAudioSourceNode render block, actor-based logging |
| ViewModel & state machine | 1.0 | TracingState enum, finger event handling, batch point flushing |
| Views & accessibility | 1.5 | 7 SwiftUI views, 26+ accessibility attributes, DirectTouchContainer |
| Unit tests | 0.5 | 40 tests across geometry, ViewModel, and path sampling |
| Bug fixes & polish | 1.0 | Closed-path progress wrapping, Swift 6 concurrency fixes, VoiceOver tracing |
| README & submission | 0.5 | This document |
| **Total** | **~8 hours** | |

## 4. Decisions & Trade-offs

**`@Observable` over `ObservableObject`** — The project uses Xcode 26 with `SWIFT_UPCOMING_FEATURE_MEMBER_IMPORT_VISIBILITY`, which breaks Combine's `@Published` re-export from SwiftUI. `@Observable` (iOS 17+) eliminates the Combine dependency and provides finer-grained change tracking — only views reading a changed property re-render.

**`actor LoggingService` for thread-safe data collection** — Finger events arrive at 60Hz on `@MainActor`. The logging service is a Swift `actor`, providing compiler-guaranteed thread safety without manual locks or DispatchQueues. Points are batched and flushed every 100ms (6 points per actor hop) to minimize context switches.

**`DirectTouchContainer` (UIViewRepresentable) for VoiceOver tracing** — VoiceOver intercepts single-finger drag gestures for its own navigation, which kills SwiftUI's `DragGesture`. No pure SwiftUI modifier reliably prevents this. The `UIAccessibilityTraits.allowsDirectInteraction` trait is Apple's official solution (used in GarageBand, Notes). Wrapping it in `UIViewRepresentable` is the standard SwiftUI bridge pattern.

**Batch point flushing over per-event logging** — Recording every finger position individually would require 60 actor hops per second. Buffering on `@MainActor` and flushing every 100ms reduces this to 10 hops/second with negligible data loss risk. Vertex events are sent immediately (timestamp precision matters for landmark analysis).

**`nonisolated(unsafe)` for audio thread communication** — The `AVAudioSourceNode` render block runs on a real-time audio thread where Swift concurrency (`await`, actor hops) is prohibited. Frequency and amplitude are stored as `nonisolated(unsafe) var Float` — naturally atomic on ARM64 per Apple's WWDC audio sample code pattern.

**Maximum progress tracking for closed-path completion** — On a closed path (circle), completing the full loop brings the finger back near the start. The last point's progress wraps to ~0.0, making a completed trace look abandoned. Tracking the maximum progress reached during the trial correctly identifies completion regardless of final finger position.

## 5. Least Complete Area

**Audio amplitude ramping.** The current implementation uses a simplified amplitude assignment (`let currentAmp = targetAmp`) rather than a proper linear ramp over the attack time constant. This can produce subtle audible clicks when amplitude changes abruptly. A production version would implement per-sample linear interpolation between the current and target amplitude.

**JSON export sharing.** The `LoggingService.exportSession()` writes structured JSON to the Documents directory, but there is no `ShareLink` or share sheet in the UI for the evaluator to easily access the file. Adding this would take ~30 minutes.

**Participant configuration.** The `participantID` is hardcoded to `"demo-participant"`. A real research instrument would have a configuration screen for entering participant IDs, selecting study conditions, and configuring practice vs. data-collection trials.

## 6. Research Relevance

This application could serve as a research instrument for studying motor skill acquisition and spatial awareness in blind and low-vision users. The per-trial data captures standard Fitts' Law metrics — mean absolute deviation, movement speed, air time, and completion time — enabling quantitative analysis of tracing accuracy under different feedback conditions. By toggling haptic-only, audio-only, or combined feedback through the protocol-injected service architecture, researchers could run within-subject comparisons of multimodal feedback effectiveness without modifying application code. The vertex hit data specifically supports studying how BLV users build mental maps of shape geometry through haptic landmarks — each vertex event records the exact finger position and deviation at contact, enabling post-hoc analysis at different proximity thresholds without re-running the study. The structured JSON export with device metadata and session identifiers supports multi-device, multi-participant study designs with reproducible data provenance.

## Architecture

```
Shape Tracer HFM/
├── Constants/           Named research parameters (haptic, audio, geometry)
├── Models/              Codable data types (ShapeDescriptor, TracePoint, TrialResult)
├── Geometry/            Pure math — zero framework dependencies
│   ├── PathSampler      Discretizes shapes into point arrays
│   └── GeometryEngine   Deviation, progress, vertex proximity, velocity
├── Service/
│   ├── Protocols/       HapticServiceProtocol, AudioServiceProtocol, LoggingServiceProtocol
│   ├── HapticService    CHHapticEngine implementation
│   ├── AudioService     AVAudioEngine + AVAudioSourceNode sine synthesis
│   └── LoggingService   Actor — thread-safe trial data collection
├── ViewModels/
│   └── TraceViewModel   @Observable state machine, orchestrates services
└── Views/               All SwiftUI
    ├── HomeView         Shape selection grid
    ├── TraceView        Composition + engine lifecycle
    ├── TraceCanvasView  DragGesture + path rendering
    ├── FeedbackOverlay  Real-time deviation + progress display
    ├── ResultView       Metrics + expandable analytics
    └── Components/      ShapeOutlineShape, AccessibleButtonStyle, DirectTouchContainer
```

## Testing

40 unit tests across 3 test suites:

- **GeometryEngineTests** (18 tests) — deviation accuracy, signed deviation, path progress monotonicity, vertex proximity detection, velocity computation, segment distance edge cases
- **PathSamplerTests** (8 tests) — sample count density, points-on-path verification, no duplicate samples, centered rect computation
- **TraceViewModelTests** (14 tests) — state machine transitions, haptic/audio triggering on finger move, vertex feedback firing exactly once, audio frequency Y-position mapping, circle-no-vertex verification

Run tests: `Cmd + U` in Xcode or `xcodebuild test -scheme "Shape Tracer HFM" -destination "platform=iOS Simulator,name=iPhone 17"`

## Requirements

- Xcode 26.2+
- iOS 17.0+ deployment target
- Physical iPhone recommended for haptic and audio testing (Simulator lacks Taptic Engine)
