import AppKit
import Combine
import SwiftUI

private struct DisplaySpeeds: Equatable {
    let download: Double
    let upload: Double
}

@MainActor
struct StatusBarCatAnimationConfiguration: Equatable {
    let showsCat: Bool
    let catCharacter: String
    let catSpeedMultiplier: Double
    let catRotationEnabled: Bool
    let catRotationIntervalMinutes: Double
    let customCharacterRevision: Int

    init(settings: StatusBarSettings, customCharacterRevision: Int) {
        self.showsCat = settings.showsCat
        self.catCharacter = settings.catCharacter
        self.catSpeedMultiplier = settings.catSpeedMultiplier
        self.catRotationEnabled = settings.catRotationEnabled
        self.catRotationIntervalMinutes = settings.catRotationIntervalMinutes
        self.customCharacterRevision = customCharacterRevision
    }
}

@MainActor
final class ApplicationTrafficVisibilityScheduler {
    private let resumeDelay: Duration
    private let pauseDelay: Duration
    private let isDetailWindowVisible: () -> Bool
    private let setApplicationTrafficVisible: (Bool) -> Void
    private var resumeTask: Task<Void, Never>?
    private var pauseTask: Task<Void, Never>?

    init(
        resumeDelay: Duration = .milliseconds(500),
        pauseDelay: Duration = .seconds(30),
        isDetailWindowVisible: @escaping () -> Bool,
        setApplicationTrafficVisible: @escaping (Bool) -> Void
    ) {
        self.resumeDelay = resumeDelay
        self.pauseDelay = pauseDelay
        self.isDetailWindowVisible = isDetailWindowVisible
        self.setApplicationTrafficVisible = setApplicationTrafficVisible
    }

    func scheduleResume() {
        pauseTask?.cancel()
        pauseTask = nil
        resumeTask?.cancel()
        let resumeDelay = self.resumeDelay
        resumeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: resumeDelay)
            guard let self, self.isDetailWindowVisible() else { return }
            self.setApplicationTrafficVisible(true)
        }
    }

    func schedulePause() {
        resumeTask?.cancel()
        resumeTask = nil
        pauseTask?.cancel()
        let pauseDelay = self.pauseDelay
        pauseTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: pauseDelay)
            guard let self, !self.isDetailWindowVisible() else { return }
            self.setApplicationTrafficVisible(false)
        }
    }

    func invalidate() {
        resumeTask?.cancel()
        resumeTask = nil
        pauseTask?.cancel()
        pauseTask = nil
    }
}

@MainActor
final class StatusBarController {
    private let monitor: NetworkMonitor
    private let settings: StatusBarSettings
    private let appPreferences: AppPreferences
    private let notificationController: NetworkNotificationController
    private let customCharacterStore: CustomCharacterStore
    private let powerObserver: SystemPowerObserver
    private let openPreferences: () -> Void
    private let showAbout: () -> Void
    private let statusItem: NSStatusItem
    private let detailsWindowController: DetailsWindowController
    private var applicationTrafficVisibilityScheduler: ApplicationTrafficVisibilityScheduler?
    private var cancellables: Set<AnyCancellable> = []
    private var lastRenderSignature: StatusBarRenderSignature?
    private var lastColorTimeBucket: Int?  // Tracked separately for color pipeline decoupling
    private var catAnimation: RunCatAnimation?
    private var lastCatAnimationConfiguration: StatusBarCatAnimationConfiguration?
    private var currentCatFrameIndex: Int?
    private var currentCatCharacter: CharacterAsset = CharacterAsset(builtIn: .defaultCat)
    private var renderCoalesceTimer: Timer?
    private var appearanceObservation: NSKeyValueObservation?
    private var needsRender = false
    private var pendingAnimationPlaybackCountsByCharacter: [String: UInt64] = [:]
    private var animationPlaybackFlushTimer: Timer?
    private let renderedImageCache = StatusBarRenderedImageCache(limit: 12)
    private var renderCoalesceInterval: TimeInterval = 1.0 / 15.0

    var samplingDiagnostics: NetworkSamplingDiagnostics {
        monitor.samplingDiagnostics
    }

    init(
        monitor: NetworkMonitor,
        settings: StatusBarSettings,
        appPreferences: AppPreferences,
        customCharacterStore: CustomCharacterStore,
        powerObserver: SystemPowerObserver,
        notificationController: NetworkNotificationController,
        openPreferences: @escaping () -> Void,
        showAbout: @escaping () -> Void
    ) {
        self.monitor = monitor
        self.settings = settings
        self.appPreferences = appPreferences
        self.notificationController = notificationController
        self.customCharacterStore = customCharacterStore
        self.powerObserver = powerObserver
        self.openPreferences = openPreferences
        self.showAbout = showAbout
        self.statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.detailsWindowController = DetailsWindowController(
            monitor: monitor,
            appPreferences: appPreferences,
            customCharacterStore: customCharacterStore,
            openPreferences: openPreferences
        )
        let detailsWindowController = self.detailsWindowController
        self.applicationTrafficVisibilityScheduler = ApplicationTrafficVisibilityScheduler(
            isDetailWindowVisible: { [weak detailsWindowController] in
                detailsWindowController?.isVisible == true
            },
            setApplicationTrafficVisible: { [weak monitor] visible in
                monitor?.isApplicationTrafficVisible = visible
            }
        )

        configureStatusItem()
        configureObservers()
        configureDetailsWindowObserver()
        monitor.start()
        updateStatusItem()
    }

    private func configureStatusItem() {
        guard let button = statusItem.button else { return }
        button.action = #selector(toggleDetailsWindow(_:))
        button.target = self
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.imagePosition = .noImage
        button.imageScaling = .scaleNone
        button.title = ""
        button.wantsLayer = false
        let accessibilityLabel = text("NetBar 网络流量", "NetBar Network Traffic")
        let accessibilityHelp = text("点击查看网络流量明细", "Click to view network traffic details")
        button.toolTip = accessibilityHelp
        button.setAccessibilityLabel(accessibilityLabel)
        button.setAccessibilityHelp(accessibilityHelp)

        ensureStatusBarAppearanceObservation(for: button)
    }

    private func configureObservers() {
        monitor.$snapshot
            .map { snapshot in
                DisplaySpeeds(download: snapshot.downloadBytesPerSecond, upload: snapshot.uploadBytesPerSecond)
            }
            .removeDuplicates()
            .sink { [weak self] speeds in
                let total = speeds.download + speeds.upload
                if total < 100 {
                    self?.renderCoalesceInterval = 1.0
                } else if total < 10_000 {
                    self?.renderCoalesceInterval = 1.0 / 5.0
                } else {
                    self?.renderCoalesceInterval = 1.0 / 15.0
                }
                self?.requestRender()
            }
            .store(in: &cancellables)

        monitor.$snapshot
            .removeDuplicates()
            .sink { [weak self] _ in
                self?.handleNetworkIntelligenceUpdate()
            }
            .store(in: &cancellables)

        monitor.$systemResources
            .removeDuplicates()
            .sink { [weak self] _ in
                guard let self else { return }
                guard self.settings.showsCat else { return }
                guard self.settings.resolvedAnimationSpeedSource != .networkSpeed else { return }
                self.requestRender()
            }
            .store(in: &cancellables)

        settings.objectWillChange
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.configureAnimationMetricSampling()
                self?.setupCatAnimationIfNeeded()
                self?.requestRender()
            }
            .store(in: &cancellables)

        customCharacterStore.objectWillChange
            .debounce(for: .milliseconds(100), scheduler: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.setupCatAnimationIfNeeded(force: true)
                self?.requestRender()
            }
            .store(in: &cancellables)

        appPreferences.$appearanceMode.sink { [weak self] _ in
            DispatchQueue.main.async {
                self?.lastRenderSignature = nil
                self?.lastColorTimeBucket = nil
                self?.renderedImageCache.removeAll()
                self?.requestRender()
            }
        }
        .store(in: &cancellables)

        appPreferences.$networkIntelligenceSettings
            .sink { [weak self] settings in
                self?.monitor.configureHistory(settings: settings)
                self?.requestRender()
            }
            .store(in: &cancellables)

        powerObserver.$isScreenLocked
            .removeDuplicates()
            .sink { [weak self] isLocked in
                guard let self else { return }
                if isLocked {
                    self.flushAnimationPlaybackCount()
                    self.catAnimation?.pauseForScreenLock()
                    self.monitor.setScreenLockedForSampling(true)
                } else {
                    self.monitor.setScreenLockedForSampling(false)
                    self.catAnimation?.resumeFromScreenLock()
                    self.lastRenderSignature = nil
                    self.requestRender()
                }
            }
            .store(in: &cancellables)

        powerObserver.$isLowPowerMode
            .removeDuplicates()
            .sink { [weak self] isLowPower in
                self?.monitor.setPowerSaveMode(isLowPower)
            }
            .store(in: &cancellables)

        configureAnimationMetricSampling()
        setupCatAnimationIfNeeded(force: true)
    }

    func shutdown() {
        applicationTrafficVisibilityScheduler?.invalidate()
        catAnimation?.setActive(false)
        catAnimation = nil
        renderCoalesceTimer?.invalidate()
        renderCoalesceTimer = nil
        appearanceObservation = nil
        animationPlaybackFlushTimer?.invalidate()
        animationPlaybackFlushTimer = nil
        cancellables.removeAll()
        monitor.stop()
    }

    private func handleNetworkIntelligenceUpdate() {
        let settings = appPreferences.networkIntelligenceSettings
        let events = monitor.refreshIntelligence(
            settings: settings,
            language: appPreferences.resolvedLanguage
        )
        for event in events {
            Task { @MainActor [weak self] in
                await self?.notificationController.handle(event, settings: settings)
            }
        }
    }

    private func configureAnimationMetricSampling() {
        monitor.configureAnimationMetricSampling(
            showsAnimation: settings.showsCat,
            speedSource: settings.resolvedAnimationSpeedSource
        )
    }

    private func setupCatAnimation() {
        let validCharacterID = customCharacterStore.validCharacterID(for: settings.catCharacter)
        if validCharacterID != settings.catCharacter {
            settings.catCharacter = validCharacterID
        }
        let character = CharacterAsset.resolve(
            id: validCharacterID,
            customCharacters: customCharacterStore.characters
        )
        
        if settings.showsCat {
            if catAnimation == nil {
                catAnimation = RunCatAnimation(
                    character: character,
                    speedMultiplier: settings.catSpeedMultiplier,
                    onFrameChange: { [weak self] frameIndex in
                        self?.currentCatFrameIndex = frameIndex
                        self?.requestRender()
                    }
                )
                catAnimation?.onCharacterChange = { [weak self] newCharacter in
                    self?.currentCatCharacter = CharacterAsset(builtIn: newCharacter)
                    self?.settings.catCharacter = newCharacter.id
                }
                catAnimation?.onPlaybackComplete = { [weak self] characterID in
                    self?.recordAnimationPlaybackCompleted(characterID: characterID)
                }
                currentCatCharacter = character
            } else if character != currentCatCharacter {
                // Character changed, recreate animation
                catAnimation?.setActive(false)
                catAnimation = RunCatAnimation(
                    character: character,
                    speedMultiplier: settings.catSpeedMultiplier,
                    onFrameChange: { [weak self] frameIndex in
                        self?.currentCatFrameIndex = frameIndex
                        self?.requestRender()
                    }
                )
                catAnimation?.onCharacterChange = { [weak self] newCharacter in
                    self?.currentCatCharacter = CharacterAsset(builtIn: newCharacter)
                    self?.settings.catCharacter = newCharacter.id
                }
                catAnimation?.onPlaybackComplete = { [weak self] characterID in
                    self?.recordAnimationPlaybackCompleted(characterID: characterID)
                }
                currentCatCharacter = character
            } else {
                // Same character, just update speed
                catAnimation?.setSpeedMultiplier(settings.catSpeedMultiplier)
            }
            // Configure rotation
            catAnimation?.configureRotation(
                enabled: settings.catRotationEnabled && !character.isCustom,
                intervalMinutes: settings.catRotationIntervalMinutes
            )
            catAnimation?.setActive(true)
        } else {
            catAnimation?.setActive(false)
            catAnimation = nil
            currentCatFrameIndex = nil
            flushAnimationPlaybackCount()
        }
    }

    private func setupCatAnimationIfNeeded(force: Bool = false) {
        let configuration = StatusBarCatAnimationConfiguration(
            settings: settings,
            customCharacterRevision: customCharacterStore.revision
        )
        guard force || configuration != lastCatAnimationConfiguration else { return }
        setupCatAnimation()
        lastCatAnimationConfiguration = StatusBarCatAnimationConfiguration(
            settings: settings,
            customCharacterRevision: customCharacterStore.revision
        )
    }

    private func recordAnimationPlaybackCompleted(characterID: String) {
        pendingAnimationPlaybackCountsByCharacter[characterID, default: 0] += 1
        guard animationPlaybackFlushTimer == nil else { return }
        let timer = Timer(timeInterval: 1.0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.flushAnimationPlaybackCount()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        animationPlaybackFlushTimer = timer
    }

    private func flushAnimationPlaybackCount() {
        animationPlaybackFlushTimer?.invalidate()
        animationPlaybackFlushTimer = nil
        guard !pendingAnimationPlaybackCountsByCharacter.isEmpty else { return }
        let counts = pendingAnimationPlaybackCountsByCharacter
        pendingAnimationPlaybackCountsByCharacter = [:]
        for (characterID, count) in counts {
            monitor.recordAnimationPlayback(count: count, characterID: characterID)
        }
    }

    private func requestRender() {
        needsRender = true
        guard renderCoalesceTimer == nil else { return }
        let timer = Timer(timeInterval: renderCoalesceInterval, repeats: false) { [weak self] _ in
            Task { @MainActor in
                self?.flushRender()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        renderCoalesceTimer = timer
    }

    private func flushRender() {
        renderCoalesceTimer = nil
        guard needsRender else { return }
        needsRender = false
        updateStatusItem()
    }

    /// Menu bar vibrancy follows the wallpaper and system appearance, not just
    /// NSApp.appearance. Observe the status bar window (button.image updates emit
    /// transient button-level appearance changes) so non-template images re-render
    /// when the system menu bar text color flips.
    private func ensureStatusBarAppearanceObservation(for button: NSStatusBarButton) {
        guard appearanceObservation == nil, let window = button.window else { return }
        appearanceObservation = window.observe(\.effectiveAppearance, options: [.new]) { [weak self] _, _ in
            Task { @MainActor in
                self?.requestRender()
            }
        }
    }

    private func updateStatusItem() {
        guard !powerObserver.isScreenLocked else { return }
        guard let button = statusItem.button else { return }
        ensureStatusBarAppearanceObservation(for: button)
        let appearance = button.window?.effectiveAppearance ?? button.effectiveAppearance
        let appearanceName = appearance.name.rawValue

        // Update cat animation speed based on selected speed source
        if settings.showsCat {
            let source = settings.resolvedAnimationSpeedSource
            switch source {
            case .networkSpeed:
                catAnimation?.updateNetworkSpeed(
                    totalBytesPerSecond: UInt64(monitor.snapshot.uploadBytesPerSecond + monitor.snapshot.downloadBytesPerSecond)
                )
            case .cpuUsage, .memoryUsage, .thermalState:
                let level = AnimationSpeedMapper.activityLevel(
                    fromSystemResources: monitor.systemResources,
                    source: source
                )
                catAnimation?.updateActivityLevel(level)
            case .autoComposite:
                let totalBps = monitor.snapshot.uploadBytesPerSecond + monitor.snapshot.downloadBytesPerSecond
                let networkLevel: ActivityLevel
                if totalBps < 100 {
                    networkLevel = .idle
                } else if totalBps < 1_000 {
                    networkLevel = .low
                } else if totalBps < 100_000 {
                    networkLevel = .moderate
                } else {
                    networkLevel = .high
                }
                let compositeLevel = AnimationSpeedMapper.activityLevel(
                    fromSystemResources: monitor.systemResources,
                    source: .autoComposite,
                    networkActivityLevel: networkLevel
                )
                catAnimation?.updateActivityLevel(compositeLevel)
            }
            if currentCatFrameIndex == nil {
                currentCatFrameIndex = 0
            }
        }

        // Color pipeline: compute time bucket independently from position tracking
        let currentColorBucket = StatusBarDisplayRenderer.colorTimeBucket(forMode: settings.catColorMode)
        let renderTime = Date().timeIntervalSince1970

        let signature = StatusBarDisplayRenderer.signature(
            snapshot: monitor.snapshot,
            settings: settings,
            appearanceName: appearanceName,
            customCharacterStore: customCharacterStore,
            catFrameIndex: settings.showsCat ? currentCatFrameIndex : nil,
            renderTime: renderTime
        )
        guard signature != lastRenderSignature else {
            lastColorTimeBucket = currentColorBucket
            return
        }

        let presentation = signature.presentation
        statusItem.length = presentation.width

        let image: NSImage
        if let cached = renderedImageCache.image(for: signature) {
            image = cached
        } else {
            let scale = button.window?.screen?.backingScaleFactor ?? NSScreen.main?.backingScaleFactor ?? 2
            image = StatusBarDisplayRenderer.image(
                snapshot: monitor.snapshot,
                settings: settings,
                scale: scale,
                customCharacterStore: customCharacterStore,
                catFrameIndex: settings.showsCat ? currentCatFrameIndex : nil,
                renderTime: renderTime,
                appearance: appearance
            )
            renderedImageCache.store(image, for: signature)
        }
        button.attributedTitle = NSAttributedString(string: "")
        button.title = ""
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleNone
        button.image = image

        lastRenderSignature = signature
        lastColorTimeBucket = currentColorBucket
    }

    func showDetailsWindow(anchorToMenuBar: Bool = false) {
        detailsWindowController.show(anchor: anchorToMenuBar ? statusItem.button : nil)
        applicationTrafficVisibilityScheduler?.scheduleResume()
    }

    func clearNetworkHistory() {
        monitor.clearNetworkHistory()
    }

    func flushNetworkHistory() {
        monitor.flushNetworkHistory()
    }

    private func configureDetailsWindowObserver() {
        detailsWindowController.onWindowClosed = { [weak self] in
            self?.applicationTrafficVisibilityScheduler?.schedulePause()
        }
    }

    @objc private func toggleDetailsWindow(_ sender: AnyObject?) {
        if NSApplication.shared.currentEvent?.type == .rightMouseUp {
            showStatusMenu()
            return
        }
        if detailsWindowController.isVisible {
            detailsWindowController.toggle(anchor: statusItem.button)
        } else {
            detailsWindowController.toggle(anchor: statusItem.button)
            applicationTrafficVisibilityScheduler?.scheduleResume()
        }
    }

    private func showStatusMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(
            title: text("打开流量窗口", "Open Traffic Window"),
            action: #selector(openDetailsFromMenu(_:)),
            keyEquivalent: ""
        ))
        menu.addItem(NSMenuItem(
            title: text("偏好设置...", "Preferences..."),
            action: #selector(openPreferencesFromMenu(_:)),
            keyEquivalent: ","
        ))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: text("关于 NetBar", "About NetBar"),
            action: #selector(showAboutFromMenu(_:)),
            keyEquivalent: ""
        ))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(
            title: text("退出 NetBar", "Quit NetBar"),
            action: #selector(quitFromMenu(_:)),
            keyEquivalent: "q"
        ))
        menu.items.forEach { $0.target = self }

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func openDetailsFromMenu(_ sender: AnyObject?) {
        showDetailsWindow()
    }

    @objc private func openPreferencesFromMenu(_ sender: AnyObject?) {
        openPreferences()
    }

    @objc private func showAboutFromMenu(_ sender: AnyObject?) {
        showAbout()
    }

    @objc private func quitFromMenu(_ sender: AnyObject?) {
        NSApplication.shared.terminate(nil)
    }

    private func text(_ simplifiedChinese: String, _ english: String) -> String {
        appPreferences.text(simplifiedChinese, english)
    }
}
