import Carbon.HIToolbox
import Foundation

final class GlobalHotKey {
  enum RegistrationError: Error {
    case eventHandler(OSStatus)
    case hotKey(OSStatus)
  }

  private var hotKeyRef: EventHotKeyRef?
  private var eventHandlerRef: EventHandlerRef?
  private let action: () -> Void

  init(keyCode: UInt32, modifiers: UInt32, action: @escaping () -> Void) throws {
    self.action = action

    var eventType = EventTypeSpec(
      eventClass: OSType(kEventClassKeyboard),
      eventKind: UInt32(kEventHotKeyPressed)
    )

    let handlerStatus = InstallEventHandler(
      GetApplicationEventTarget(),
      { _, _, userData in
        guard let userData else { return OSStatus(eventNotHandledErr) }
        let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
        DispatchQueue.main.async {
          hotKey.action()
        }
        return noErr
      },
      1,
      &eventType,
      Unmanaged.passUnretained(self).toOpaque(),
      &eventHandlerRef
    )

    guard handlerStatus == noErr else {
      throw RegistrationError.eventHandler(handlerStatus)
    }

    let hotKeyID = EventHotKeyID(signature: 0x5348_4953, id: 1)  // "SHIS"
    let registrationStatus = RegisterEventHotKey(
      keyCode,
      modifiers,
      hotKeyID,
      GetApplicationEventTarget(),
      0,
      &hotKeyRef
    )

    guard registrationStatus == noErr else {
      if let eventHandlerRef {
        RemoveEventHandler(eventHandlerRef)
      }
      throw RegistrationError.hotKey(registrationStatus)
    }
  }

  deinit {
    if let hotKeyRef {
      UnregisterEventHotKey(hotKeyRef)
    }
    if let eventHandlerRef {
      RemoveEventHandler(eventHandlerRef)
    }
  }
}
