**R138736: Technical Round**

## 1. Summary

ShapeTrace HFM lets users trace geometric shapes on screen with their finger while receiving real-time multimodal feedback:

- **5 shapes**: Square, Circle, Triangle, Rectangle, Star
- **Haptic feedback**: CHHapticEngine with continuous intensity/sharpness that varies with tracing accuracy. Enhanced double-pulse haptic at shape vertices (corners) as spatial landmarks.
- **Audio feedback**: Real-time sine wave synthesis via AVAudioSourceNode. Pitch maps to finger Y position (sonification), amplitude increases when drifting off-path.
- **Research data logging**: Each trial records timestamped trace points, vertex hit events, and computes Fitts' Law metrics (mean absolute deviation, speed, air time, completion time, size consistency).
- **VoiceOver support**: Spoken vertex announcements during tracing, full trial summary on completion. DirectTouchContainer enables tracing with VoiceOver active.

### Screenshots & Demo

| Home Screen | Tracing (Accurate) | Tracing (Off Path) | Results |
|---|---|---|---|
| ![Home](screenshots/home_shape_selection.PNG) | ![Accurate](screenshots/triangle_perfectly.PNG) | ![Off Path](screenshots/triangle_wrong.PNG) | ![Results](screenshots/result_collapsed.PNG) |

A screen recording of the full app demo is included: [demo_ScreenRecording.mov](screenshots/demo_ScreenRecording.mov)

## 2. Focus Areas

I implemnted `CHHapticEngine` with `CHHapticAdvancedPatternPlayer` over `UIImpactFeedbackGenerator` because research app requires parametric control, mapping deviation to intensity and sharpness per-frame at 60Hz. `UIImpactFeedbackGenerator` only offers preset styles (light/medium/heavy), which cannot encode continuous data.

I used `AVAudioEngine` + `AVAudioSourceNode` to generate sine waves with a phase accumulator, rather than `AVAudioPlayer` with audio files. This enables real-time frequency modulation, the tone's pitch tracks the finger's Y position, providing spatial information through sonification. The `.measurement` audio session mode bypasses system audio processing for accurate frequency reproduction.

Here Protocol-oriented architecture for testability. Every service (haptic, audio, logging) has a protocol. The ViewModel depends on protocol abstractions, not concrete types.

Accessibility as Every interactive element has `.accessibilityLabel`, `.accessibilityHint`, and `.accessibilityValue`. The tracing canvas uses `UIAccessibilityTraits.allowsDirectInteraction` (via `UIViewRepresentable` bridge) to enable finger tracing with VoiceOver active.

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

DirectTouchContainer (UIViewRepresentable), VoiceOver intercepts all single-finger drags for its own navigation, which blocks SwiftUI's DragGesture. Tried multiple SwiftUI modifiers but none worked reliably. Used UIAccessibilityTraits.allowsDirectInteraction via a UIViewRepresentable bridge — the same approach Apple uses in GarageBand and Notes.

nonisolated(unsafe) for audio thread, The AVAudioSourceNode render block runs on a real-time audio thread where await and actor hops are prohibited. Frequency and amplitude are stored as nonisolated(unsafe) var Float — naturally atomic on ARM64, matching Apple's WWDC audio sample pattern.

Max progress tracking for closed paths,  On closed shapes (circle, square), completing the full loop brings the finger back near the start, making progress wrap to ~0.0. Fixed by tracking the highest progress reached during the trial instead of checking only the last point.

CHHapticEngine over UIImpactFeedbackGenerator, Research requires continuous parametric control of intensity and sharpness per frame. UIImpactFeedbackGenerator only offers preset styles (light/medium/heavy) which can't encode tracing deviation data.

AVAudioSourceNode over AVAudioPlayer, Real-time sine wave synthesis allows pitch to track the finger's Y position frame-by-frame. Pre-recorded audio files can't do frequency modulation in real time.

## 5. Least Complete Area

1. Session logging: Currently each trial's results are computed and shown but not persisted across sessions. Adding a SessionLog model that collects all trials with device metadata and exports as structured JSON would make this a proper research instrument where no trial data is lost.

2. Data export: Trial results are computed and displayed but there's no way to share or export the data from the app.

3. Audio amplitude ramping:  Currently amplitude changes happen instantly instead of ramping smoothly over a few ms. This can cause clicks in the audio. A proper implementation would interpolate between old and new amplitude per-sample in the render block.

4. AI Assistant in app that can guild and keep motivate user to improve tracing accuracy  

## 6. Research Relevance

This APP could be used as a tool in studies exploring how blind and low-vision users learn shapes through touch and feedback. The app logs useful data for each trial, path deviation, tracing speed, pause time, and which vertices were reached, so researchers can measure how well someone traced a shape and how they improved over multiple attempts. Since the haptic and audio services are built behind protocols, a researcher could easily set up different conditions to compare which feedback mode helps users trace more accurately. if a participant consistently hits 4 out of 4 corners on a square, that suggests they've internalized the shape's structure.

## Project Structure Files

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

19 unit tests across App:

GeometryEngineTests (8 tests), checks deviation calculation on and off path, signed deviation, path progress at start, vertex detection and miss cases, velocity computation
PathSamplerTests (3 tests), checks sample count matches expected density, circle samples lie on circumference, centered rect is actually centered
TraceViewModelTests (8 tests), checks state transitions, haptic and audio get called on finger move, audio pitch maps to Y position, vertex triggers haptic once per corner, circle never triggers vertex feedback

## Requirements

- iOS 17.0+ deployment target
- Physical iPhone recommended for haptic and audio testing 
