//
//  KeyboardFeedback.swift
//  Keyboard
//
//  Created by ensan on 2020/11/26.
//  Copyright © 2020 ensan. All rights reserved.
//

import AVFoundation
import func AudioToolbox.AudioServicesPlaySystemSound
import typealias AudioToolbox.SystemSoundID
import Foundation
import class UIKit.UIImpactFeedbackGenerator

/// 低めで丸みのある「コトコト」系打鍵音をその場で合成して鳴らす（自分用キーボード開発）。
/// 音源ファイルを持たず、短い減衰する低音のバーストを生成する。
/// 消音モードでも鳴るよう AVAudioSession のカテゴリは .playback を使うが、
/// キーボード拡張での実際の挙動（フルアクセス要否含む）は実機確認が必要。
private enum SoftThockSound {
    @MainActor private static var players: [AVAudioPlayer] = []
    @MainActor private static var sessionConfigured = false
    @MainActor private static var cache: [Int: Data] = [:]

    @MainActor
    static func play(key: String, pack: String) {
        if !sessionConfigured {
            sessionConfigured = true
            try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        let pack = Extension.SettingProvider.keySoundPack
        guard let base64 = EmbeddedKeySounds.packs[pack]?[key] ?? EmbeddedKeySounds.packs["Alpacas"]?[key],
              let data = Data(base64Encoded: base64),
              let player = try? AVAudioPlayer(data: data) else {
            return
        }
        player.volume = 1.0
        players.removeAll { !$0.isPlaying }
        players.append(player)
        player.play()
    }

    @MainActor
    static func play(baseFrequency: Double) {
        if !sessionConfigured {
            sessionConfigured = true
            try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
            try? AVAudioSession.sharedInstance().setActive(true)
        }
        let key = Int(baseFrequency)
        let data = cache[key] ?? makeWAV(baseFrequency: baseFrequency)
        cache[key] = data
        guard let player = try? AVAudioPlayer(data: data) else {
            return
        }
        player.volume = 0.9
        players.removeAll { !$0.isPlaying }
        players.append(player)
        player.play()
    }

    /// 16bit PCM WAVを生成する。基音＋倍音を指数減衰させ、柔らかい打鍵感にする。
    private static func makeWAV(baseFrequency: Double) -> Data {
        let sampleRate = 44_100.0
        let duration = 0.09
        let frameCount = Int(sampleRate * duration)
        var samples = Data()
        samples.reserveCapacity(frameCount * 2)
        for frame in 0 ..< frameCount {
            let t = Double(frame) / sampleRate
            let envelope = exp(-t * 55.0)
            let value = envelope * (
                0.75 * sin(2.0 * .pi * baseFrequency * t)
                    + 0.25 * sin(2.0 * .pi * baseFrequency * 2.02 * t)
                    + 0.08 * sin(2.0 * .pi * baseFrequency * 3.1 * t)
            )
            let clamped = max(-1.0, min(1.0, value))
            var intSample = Int16(clamped * 32_767.0).littleEndian
            withUnsafeBytes(of: &intSample) { samples.append(contentsOf: $0) }
        }
        var wav = Data()
        func appendString(_ string: String) { wav.append(contentsOf: Array(string.utf8)) }
        func appendUInt32(_ value: UInt32) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { wav.append(contentsOf: $0) }
        }
        func appendUInt16(_ value: UInt16) {
            var v = value.littleEndian
            withUnsafeBytes(of: &v) { wav.append(contentsOf: $0) }
        }
        appendString("RIFF")
        appendUInt32(UInt32(36 + samples.count))
        appendString("WAVE")
        appendString("fmt ")
        appendUInt32(16)
        appendUInt16(1) // PCM
        appendUInt16(1) // mono
        appendUInt32(UInt32(sampleRate))
        appendUInt32(UInt32(sampleRate) * 2)
        appendUInt16(2)
        appendUInt16(16)
        appendString("data")
        appendUInt32(UInt32(samples.count))
        wav.append(samples)
        return wav
    }
}

private enum UIImpactFeedbackGeneratorHolder {
    @MainActor static let generator = UIImpactFeedbackGenerator(style: .light)
}
/// フィードバックを返すためのツールセット
public enum KeyboardFeedback<Extension: ApplicationSpecificKeyboardViewExtension> {
    @MainActor
    private static var enableSound: Bool {
        Extension.SettingProvider.enableSound
    }
    @MainActor
    private static var requestedHaptics: Bool {
        Extension.SettingProvider.enableHaptics
    }
    @MainActor
    private static var enableHaptics: Bool {
        SemiStaticStates.shared.hapticsAvailable && SemiStaticStates.shared.hasFullAccess && requestedHaptics
    }

    // 使えそうな音
    /* i
     1103: 高いクリック音
     1104: 純正クリック音
     1105: 木の音っぽいクリック音
     1130: 空洞のある木を叩いたような音
     1131: 電話のキーのような音
     1261: なんかいい感じ
     1306: 純正クリック音
     1396,7: 軽め
     1522: なんかいい感じ。
     1420,1429: なんかいい感じ。
     1318まで試した
     */

    /// 入力を伴う操作を行う際にフィードバックを返します。
    /// - Note: 押しはじめに鳴らす方が反応が良く感じます。
    public static func click() {
        playKeySound(key: "GENERIC_R\(Int.random(in: 0 ... 4))")
        impactOnMainActor(intensity: 0.7)
    }

    /// タブの移動、入力の確定、小仮名濁点化、カーソル移動などを伴う操作を行う際にフィードバックを返します。
    /// - Note: 押しはじめに鳴らす方が反応が良く感じます。
    public static func tabOrOtherKey() {
        playKeySound(key: "ENTER")
        impactOnMainActor(intensity: 0.75)
    }

    /// 文字の削除などを伴う操作を行う際に音を鳴らします。
    /// - Note: 押しはじめに鳴らす方が反応が良く感じます。
    public static func delete() {
        playKeySound(key: "BACKSPACE")
        impactOnMainActor(intensity: 0.75)
    }

    /// 文字の一括削除の操作を行う際にフィードバックを返します。
    public static func smoothDelete() {
        playKeySound(key: "BACKSPACE")
        impactOnMainActor(intensity: 0.8)
    }

    /// 操作のリセットを行うときにフィードバックを返します。
    public static func reset() {
        playKeySound(key: "SPACE")
        impactOnMainActor(intensity: 1)
    }

    /// systemSoundの再生のラッパー
    /// - Note: `generator.impactOccurred`はMainActor上でのみ動作する
    public static func impactOnMainActor(intensity: Double) {
        Task { @MainActor in
            if enableHaptics {
                UIImpactFeedbackGeneratorHolder.generator.impactOccurred(intensity: intensity)
            }
        }
    }

    /// 埋め込み打鍵音サンプルの再生ラッパー
    public static func playKeySound(key: String) {
        Task { @MainActor in
            if enableSound {
                SoftThockSound.play(key: key, pack: Extension.SettingProvider.keySoundPack)
            }
        }
    }

    /// systemSoundの再生のラッパー
    /// - Note: `AudioServicesPlaySystemSound`は非同期で呼び出さないと爆音が鳴ることがある
    public static func playSystemSound(_ id: SystemSoundID) {
        Task {
            if await enableSound {
                // 再生自体は非同期で実行される
                AudioServicesPlaySystemSound(id)
            }
        }
    }
}
