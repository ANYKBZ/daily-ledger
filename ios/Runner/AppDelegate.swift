import Flutter
import LocalAuthentication
import UIKit
import UniformTypeIdentifiers
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "daily_ledger/device_features",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    let features = DeviceFeatures()
    channel.setMethodCallHandler(features.handle)
  }
}

private func failure(_ code: String) -> FlutterError {
  FlutterError(code: code, message: nil, details: nil)
}

private final class DeviceFeatures: NSObject, UIDocumentPickerDelegate {
  private static let backupLimit = 16 * 1024 * 1024
  private static let reminderID = "daily_ledger.reminder"
  private var pickerResult: FlutterResult?
  private var exportDirectory: URL?
  private var authenticating = false
  private var changingReminder = false

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let arguments = call.arguments as? [String: Any] ?? [:]
    switch call.method {
    case "authenticate":
      guard let reason = arguments["reason"] as? String, !reason.isEmpty else {
        return result(failure("invalid_arguments"))
      }
      authenticate(reason, result: result)
    case "setReminder":
      setReminder(arguments, result: result)
    case "saveFile", "pickBackup":
      guard pickerResult == nil else { return result(failure("busy")) }
      guard let presenter = UIApplication.shared.connectedScenes
        .compactMap({ $0 as? UIWindowScene })
        .first(where: { $0.activationState == .foregroundActive })?
        .keyWindow?.rootViewController, presenter.presentedViewController == nil
      else { return result(failure("unavailable")) }

      let picker: UIDocumentPickerViewController
      if call.method == "saveFile" {
        guard let content = arguments["content"] as? String,
              let name = arguments["filename"] as? String,
              !name.contains("/"), !name.contains("\\"),
              name.hasSuffix(".json") || name.hasSuffix(".csv")
        else { return result(failure("invalid_arguments")) }
        if name.hasSuffix(".json") && content.utf8.count > Self.backupLimit {
          return result(failure("too_large"))
        }
        let directory = FileManager.default.temporaryDirectory
          .appendingPathComponent(UUID().uuidString, isDirectory: true)
        let file = directory.appendingPathComponent(name)
        do {
          try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: false)
          exportDirectory = directory
          try Data(content.utf8).write(to: file, options: [.atomic, .completeFileProtection])
          picker = UIDocumentPickerViewController(forExporting: [file], asCopy: true)
        } catch {
          removeExport()
          return result(failure("write_failed"))
        }
      } else {
        picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json], asCopy: false)
      }
      pickerResult = result
      picker.delegate = self
      picker.modalPresentationStyle = .formSheet
      // Require the picker's Cancel action instead of a silent swipe dismissal.
      picker.isModalInPresentation = true
      presenter.present(picker, animated: true)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func authenticate(_ reason: String, result: @escaping FlutterResult) {
    guard !authenticating else { return result(failure("busy")) }
    let context = LAContext()
    guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: nil) else {
      return result(failure("unavailable"))
    }
    authenticating = true
    Task { @MainActor in
      defer { self.authenticating = false }
      do {
        let verified = try await context.evaluatePolicy(
          .deviceOwnerAuthentication, localizedReason: reason
        )
        result(verified)
      } catch let error as LAError where [
        LAError.Code.userCancel, .appCancel, .systemCancel, .authenticationFailed,
      ].contains(error.code) {
        result(false)
      } catch {
        result(failure("unavailable"))
      }
    }
  }

  private func setReminder(_ arguments: [String: Any], result: @escaping FlutterResult) {
    guard !changingReminder else { return result(failure("busy")) }
    guard let enabled = arguments["enabled"] as? Bool else {
      return result(failure("invalid_arguments"))
    }
    let center = UNUserNotificationCenter.current()
    if !enabled {
      center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])
      center.removeDeliveredNotifications(withIdentifiers: [Self.reminderID])
      return result(true)
    }

    guard let hour = arguments["hour"] as? Int, (0...23).contains(hour),
          let minute = arguments["minute"] as? Int, (0...59).contains(minute),
          let title = arguments["title"] as? String,
          let body = arguments["body"] as? String
    else { return result(failure("invalid_arguments")) }

    changingReminder = true
    Task { @MainActor in
      defer { self.changingReminder = false }
      do {
        guard try await center.requestAuthorization(options: [.alert, .sound]) else {
          return result(false)
        }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(
          dateMatching: DateComponents(hour: hour, minute: minute), repeats: true
        )
        try await center.add(UNNotificationRequest(
          identifier: Self.reminderID, content: content, trigger: trigger
        ))
        result(true)
      } catch {
        result(failure("reminder_failed"))
      }
    }
  }

  private func removeExport() {
    if let directory = exportDirectory {
      try? FileManager.default.removeItem(at: directory)
      exportDirectory = nil
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    let result = pickerResult
    pickerResult = nil
    if exportDirectory != nil {
      removeExport()
      result?(false)
    } else {
      result?(nil)
    }
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]
  ) {
    guard let result = pickerResult else { return }
    pickerResult = nil
    if exportDirectory != nil {
      removeExport()
      return result(!urls.isEmpty)
    }
    guard let url = urls.first, url.pathExtension.lowercased() == "json" else {
      return result(failure("invalid_file"))
    }
    DispatchQueue.global(qos: .userInitiated).async {
      let response = Self.readBackup(url)
      DispatchQueue.main.async { result(response) }
    }
  }

  private static func readBackup(_ url: URL) -> Any {
    let scoped = url.startAccessingSecurityScopedResource()
    defer { if scoped { url.stopAccessingSecurityScopedResource() } }

    var response: Any = failure("read_failed")
    var coordinationError: NSError?
    NSFileCoordinator().coordinate(readingItemAt: url, error: &coordinationError) { file in
      do {
        let info = try file.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
        guard info.isRegularFile == true else { return }
        if let size = info.fileSize, size > backupLimit {
          response = failure("too_large")
          return
        }
        // A provider's metadata can be stale. Bound the read itself, too.
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var data = Data()
        while let chunk = try handle.read(upToCount: backupLimit + 1 - data.count),
              !chunk.isEmpty {
          data.append(chunk)
          if data.count > backupLimit {
            response = failure("too_large")
            return
          }
        }
        guard let text = String(data: data, encoding: .utf8) else {
          response = failure("invalid_file")
          return
        }
        response = text
      } catch {
        response = failure("read_failed")
      }
    }
    if coordinationError != nil { return failure("read_failed") }
    return response
  }
}
