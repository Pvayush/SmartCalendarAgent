import EventKit

final class EventKitManager {
    private let store = EKEventStore()

    enum AuthState { case unknown, denied, authorized }

    func requestWriteAccess(completion: @escaping (AuthState) -> Void) {
        if #available(iOS 17.0, *) {
            store.requestWriteOnlyAccessToEvents { granted, _ in
                completion(granted ? .authorized : .denied)
            }
        } else {
            store.requestAccess(to: .event) { granted, _ in
                completion(granted ? .authorized : .denied)
            }
        }
    }

    func addEvent(title: String, when: Date, durationMinutes: Int = 30) throws {
        let event = EKEvent(eventStore: store)
        event.calendar = store.defaultCalendarForNewEvents
        event.title = title
        event.startDate = when
        event.endDate = when.addingTimeInterval(TimeInterval(durationMinutes * 60))
        try store.save(event, span: .thisEvent, commit: true)
    }
}
