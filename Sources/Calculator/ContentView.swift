import SwiftUI
import UIKit
import UserNotifications
import Combine

// MARK: - THEME

extension Color {
    init(light: (Double, Double, Double), dark: (Double, Double, Double)) {
        self.init(uiColor: UIColor(dynamicProvider: { traits in
            let c = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: c.0, green: c.1, blue: c.2, alpha: 1)
        }))
    }
}

enum AppTheme {
    static let background = Color(light: (0.96, 0.96, 0.98), dark: (0.04, 0.04, 0.07))
    static let card = Color(light: (1.00, 1.00, 1.00), dark: (0.10, 0.10, 0.14))
    static let ink = Color(light: (0.10, 0.12, 0.18), dark: (0.95, 0.95, 0.98))
    static let secondary = Color(light: (0.42, 0.45, 0.53), dark: (0.64, 0.66, 0.74))
    static let accent = Color(light: (0.33, 0.37, 0.72), dark: (0.60, 0.64, 0.98))
    static let accentFill = Color(light: (0.33, 0.37, 0.72), dark: (0.40, 0.44, 0.86))
    static let soft = Color(light: (0.91, 0.90, 0.98), dark: (0.17, 0.17, 0.28))
    static let line = Color(light: (0.86, 0.87, 0.91), dark: (0.22, 0.22, 0.29))
    static let locale = Locale(identifier: "ru_RU")
}

struct CardStyle: ViewModifier {
    var padding: CGFloat = 18

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(AppTheme.card)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .shadow(color: Color.black.opacity(0.05), radius: 10, x: 0, y: 4)
    }
}

extension View {
    func cardStyle(padding: CGFloat = 18) -> some View {
        modifier(CardStyle(padding: padding))
    }
}

// MARK: - HELPERS

enum Haptics {
    @MainActor static func tap() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    @MainActor static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }
}

enum DayKey {
    static func make(_ date: Date = Date()) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    static func offset(_ days: Int, from date: Date = Date()) -> Date {
        Calendar.current.date(byAdding: .day, value: days, to: date) ?? date
    }
}

func dueLabel(_ date: Date) -> String {
    date.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(AppTheme.locale))
}

enum FocusNotifier {
    static func schedule(after seconds: TimeInterval) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in }

        let content = UNMutableNotificationContent()
        content.title = "Фокус завершён"
        content.body = "Отличная работа! Самое время сделать перерыв."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, seconds), repeats: false)
        let request = UNNotificationRequest(identifier: "focus_end", content: content, trigger: trigger)
        center.add(request)
    }

    static func cancel() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["focus_end"])
    }
}

enum Quotes {
    static let list: [String] = [
        "Маленькие шаги каждый день приводят к большим результатам.",
        "Сделай сегодня то, за что завтра скажешь себе спасибо.",
        "Прогресс важнее совершенства.",
        "Одно важное дело, сделанное до конца, лучше десяти начатых.",
        "Дисциплина — это забота о будущем себе.",
        "Начни с самого простого шага. Дальше будет легче.",
        "Спокойный ритм побеждает суету."
    ]

    static func today() -> String {
        let day = Calendar.current.ordinality(of: .day, in: .year, for: Date()) ?? 1
        return list[day % list.count]
    }
}

// MARK: - DATA MODELS

enum TaskPriority: Int, Codable, CaseIterable, Identifiable {
    case low = 0
    case medium = 1
    case high = 2

    var id: Int { rawValue }

    var title: String {
        switch self {
        case .low: return "Низкий"
        case .medium: return "Средний"
        case .high: return "Высокий"
        }
    }

    var color: Color {
        switch self {
        case .low: return Color.green
        case .medium: return Color.orange
        case .high: return Color.red
        }
    }
}

struct PersonalTask: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var isDone: Bool
    var priority: TaskPriority
    var dueDate: Date?
    var createdAt: Date
    var completedAt: Date?

    init(
        id: UUID = UUID(),
        title: String,
        isDone: Bool = false,
        priority: TaskPriority = .medium,
        dueDate: Date? = nil,
        createdAt: Date = Date(),
        completedAt: Date? = nil
    ) {
        self.id = id
        self.title = title
        self.isDone = isDone
        self.priority = priority
        self.dueDate = dueDate
        self.createdAt = createdAt
        self.completedAt = completedAt
    }

    enum CodingKeys: String, CodingKey {
        case id, title, isDone, priority, dueDate, createdAt, completedAt
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        isDone = try c.decodeIfPresent(Bool.self, forKey: .isDone) ?? false
        priority = try c.decodeIfPresent(TaskPriority.self, forKey: .priority) ?? .medium
        dueDate = try c.decodeIfPresent(Date.self, forKey: .dueDate)
        createdAt = try c.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
        completedAt = try c.decodeIfPresent(Date.self, forKey: .completedAt)
    }
}

struct PersonalNote: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var body: String
    var date: Date
    var updatedAt: Date
    var isPinned: Bool

    init(
        id: UUID = UUID(),
        title: String,
        body: String,
        date: Date = Date(),
        updatedAt: Date = Date(),
        isPinned: Bool = false
    ) {
        self.id = id
        self.title = title
        self.body = body
        self.date = date
        self.updatedAt = updatedAt
        self.isPinned = isPinned
    }

    enum CodingKeys: String, CodingKey {
        case id, title, body, date, updatedAt, isPinned
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let created = try c.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        body = try c.decodeIfPresent(String.self, forKey: .body) ?? ""
        date = created
        updatedAt = try c.decodeIfPresent(Date.self, forKey: .updatedAt) ?? created
        isPinned = try c.decodeIfPresent(Bool.self, forKey: .isPinned) ?? false
    }
}

struct PersonalHabit: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var icon: String
    var doneDays: [String]

    init(id: UUID = UUID(), title: String, icon: String = "star.fill", doneDays: [String] = []) {
        self.id = id
        self.title = title
        self.icon = icon
        self.doneDays = doneDays
    }

    enum CodingKeys: String, CodingKey {
        case id, title, icon, doneDays
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        icon = try c.decodeIfPresent(String.self, forKey: .icon) ?? "star.fill"
        doneDays = try c.decodeIfPresent([String].self, forKey: .doneDays) ?? []
    }

    var isDoneToday: Bool {
        doneDays.contains(DayKey.make())
    }

    func isDone(on key: String) -> Bool {
        doneDays.contains(key)
    }

    var streak: Int {
        let days = Set(doneDays)
        var count = 0
        var cursor = Date()
        if !days.contains(DayKey.make(cursor)) {
            cursor = DayKey.offset(-1, from: cursor)
        }
        while days.contains(DayKey.make(cursor)) {
            count += 1
            cursor = DayKey.offset(-1, from: cursor)
        }
        return count
    }

    static var defaults: [PersonalHabit] {
        [
            PersonalHabit(title: "Прочитать 20 страниц", icon: "book.fill"),
            PersonalHabit(title: "Заняться спортом", icon: "figure.run"),
            PersonalHabit(title: "Изучить что-то новое", icon: "lightbulb.fill"),
            PersonalHabit(title: "Выпить достаточно воды", icon: "drop.fill")
        ]
    }
}

// MARK: - STORE

@MainActor
final class AppStore: ObservableObject {

    @Published var tasks: [PersonalTask] = [] {
        didSet { persist(tasks, key: Keys.tasks) }
    }

    @Published var notes: [PersonalNote] = [] {
        didSet { persist(notes, key: Keys.notes) }
    }

    @Published var habits: [PersonalHabit] = [] {
        didSet { persist(habits, key: Keys.habits) }
    }

    @Published var focusLog: [String: Int] = [:] {
        didSet { persist(focusLog, key: Keys.focus) }
    }

    private enum Keys {
        static let tasks = "personal_tasks"
        static let notes = "personal_notes"
        static let habits = "personal_habits"
        static let focus = "personal_focus_log"
    }

    init() {
        load()
    }

    private func persist<T: Encodable>(_ value: T, key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func read<T: Decodable>(_ type: T.Type, key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private func load() {
        tasks = read([PersonalTask].self, key: Keys.tasks) ?? []
        notes = read([PersonalNote].self, key: Keys.notes) ?? []
        habits = read([PersonalHabit].self, key: Keys.habits) ?? PersonalHabit.defaults
        focusLog = read([String: Int].self, key: Keys.focus) ?? [:]
    }

    func resetAll() {
        tasks = []
        notes = []
        habits = PersonalHabit.defaults
        focusLog = [:]
    }

    var activeTasks: [PersonalTask] {
        tasks.filter { !$0.isDone }.sorted { a, b in
            switch (a.dueDate, b.dueDate) {
            case let (x?, y?):
                if x != y { return x < y }
            case (_?, nil):
                return true
            case (nil, _?):
                return false
            default:
                break
            }
            if a.priority != b.priority {
                return a.priority.rawValue > b.priority.rawValue
            }
            return a.createdAt > b.createdAt
        }
    }

    var tasksDoneToday: Int {
        tasks.filter { task in
            guard task.isDone, let d = task.completedAt else { return false }
            return Calendar.current.isDateInToday(d)
        }.count
    }

    func addTask(_ task: PersonalTask) {
        tasks.insert(task, at: 0)
    }

    func updateTask(_ task: PersonalTask) {
        guard let i = tasks.firstIndex(where: { $0.id == task.id }) else { return }
        tasks[i] = task
    }

    func toggleTask(_ id: UUID) {
        guard let i = tasks.firstIndex(where: { $0.id == id }) else { return }
        var task = tasks[i]
        task.isDone.toggle()
        task.completedAt = task.isDone ? Date() : nil
        tasks[i] = task
    }

    func deleteTask(_ id: UUID) {
        tasks.removeAll { $0.id == id }
    }

    var sortedNotes: [PersonalNote] {
        notes.sorted { a, b in
            if a.isPinned != b.isPinned { return a.isPinned }
            return a.updatedAt > b.updatedAt
        }
    }

    @discardableResult
    func addNote() -> UUID {
        let note = PersonalNote(title: "", body: "")
        notes.insert(note, at: 0)
        return note.id
    }

    func updateNote(_ id: UUID, title: String, body: String) {
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        if notes[i].title == title && notes[i].body == body { return }
        var note = notes[i]
        note.title = title
        note.body = body
        note.updatedAt = Date()
        notes[i] = note
    }

    func togglePin(_ id: UUID) {
        guard let i = notes.firstIndex(where: { $0.id == id }) else { return }
        var note = notes[i]
        note.isPinned.toggle()
        notes[i] = note
    }

    func deleteNote(_ id: UUID) {
        notes.removeAll { $0.id == id }
    }

    var habitsDoneToday: Int {
        let key = DayKey.make()
        return habits.filter { $0.doneDays.contains(key) }.count
    }

    func addHabit(_ habit: PersonalHabit) {
        habits.append(habit)
    }

    func updateHabit(_ habit: PersonalHabit) {
        guard let i = habits.firstIndex(where: { $0.id == habit.id }) else { return }
        var updated = habit
        updated.doneDays = habits[i].doneDays
        habits[i] = updated
    }

    func toggleHabit(_ id: UUID) {
        guard let i = habits.firstIndex(where: { $0.id == id }) else { return }
        var habit = habits[i]
        let key = DayKey.make()
        if let idx = habit.doneDays.firstIndex(of: key) {
            habit.doneDays.remove(at: idx)
        } else {
            habit.doneDays.append(key)
        }
        habits[i] = habit
    }

    func deleteHabit(_ id: UUID) {
        habits.removeAll { $0.id == id }
    }

    func addFocus(minutes: Int) {
        let key = DayKey.make()
        focusLog[key] = (focusLog[key] ?? 0) + minutes
    }

    func focusMinutes(on date: Date) -> Int {
        focusLog[DayKey.make(date)] ?? 0
    }
}

// MARK: - MAIN APPLICATION

struct ContentView: View {

    @StateObject private var store = AppStore()
    @AppStorage("appearance") private var appearance = 0
    @State private var selectedTab = 0

    private var scheme: ColorScheme? {
        switch appearance {
        case 1: return .light
        case 2: return .dark
        default: return nil
        }
    }

    var body: some View {
        TabView(selection: $selectedTab) {

            DashboardView(selectedTab: $selectedTab)
                .tabItem { Label("Главная", systemImage: "house.fill") }
                .tag(0)

            TasksView()
                .tabItem { Label("Задачи", systemImage: "checkmark.circle") }
                .tag(1)

            NotesView()
                .tabItem { Label("Заметки", systemImage: "note.text") }
                .tag(2)

            HabitsView()
                .tabItem { Label("Привычки", systemImage: "repeat") }
                .tag(3)

            FocusView()
                .tabItem { Label("Фокус", systemImage: "timer") }
                .tag(4)
        }
        .tint(AppTheme.accent)
        .environmentObject(store)
        .environment(\.locale, AppTheme.locale)
        .preferredColorScheme(scheme)
    }
}

// MARK: - SHARED COMPONENTS

struct SectionHeader: View {
    let title: String
    var actionTitle: String? = nil
    var action: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.title3.bold())
                .foregroundStyle(AppTheme.ink)

            Spacer()

            if let actionTitle, let action {
                Button(actionTitle, action: action)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.accent)
            }
        }
    }
}

struct EmptyState: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundStyle(AppTheme.accent)

            Text(title)
                .font(.headline)
                .foregroundStyle(AppTheme.ink)

            Text(subtitle)
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

struct ProgressRing: View {
    let progress: Double
    var lineWidth: CGFloat = 12

    var body: some View {
        ZStack {
            Circle()
                .stroke(AppTheme.soft, lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: CGFloat(min(max(progress, 0), 1)))
                .stroke(
                    AppTheme.accent,
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
        }
    }
}

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let progress: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.headline)
                .foregroundStyle(AppTheme.accent)

            Text(value)
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)

            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.secondary)
                .lineLimit(1)

            ProgressView(value: min(max(progress, 0), 1))
                .tint(AppTheme.accent)
        }
        .cardStyle(padding: 14)
    }
}

struct FocusDay {
    let label: String
    let minutes: Int
    let isToday: Bool
}

struct WeekFocusCard: View {
    @EnvironmentObject private var store: AppStore

    private var days: [FocusDay] {
        (0..<7).reversed().map { offset -> FocusDay in
            let date = DayKey.offset(-offset)
            return FocusDay(
                label: date.formatted(.dateTime.weekday(.abbreviated).locale(AppTheme.locale)),
                minutes: store.focusMinutes(on: date),
                isToday: offset == 0
            )
        }
    }

    var body: some View {
        let items = days
        let maxMinutes = max(items.map { $0.minutes }.max() ?? 0, 30)
        let total = items.reduce(0) { $0 + $1.minutes }

        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Фокус за неделю")
                    .font(.title3.bold())
                    .foregroundStyle(AppTheme.ink)

                Spacer()

                Text("\(total) мин")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(AppTheme.secondary)
            }

            HStack(alignment: .bottom, spacing: 10) {
                ForEach(items, id: \.label) { item in
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(item.isToday ? AppTheme.accent : AppTheme.soft)
                            .frame(height: max(6, CGFloat(item.minutes) / CGFloat(maxMinutes) * 70))

                        Text(item.label)
                            .font(.caption2)
                            .foregroundStyle(item.isToday ? AppTheme.ink : AppTheme.secondary)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 96, alignment: .bottom)
        }
        .cardStyle()
    }
}

// MARK: - DASHBOARD

struct DashboardView: View {

    @EnvironmentObject private var store: AppStore
    @Binding var selectedTab: Int
    @AppStorage("userName") private var userName = ""
    @State private var showingSettings = false

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 5..<12: return "Доброе утро"
        case 12..<18: return "Добрый день"
        case 18..<23: return "Добрый вечер"
        default: return "Доброй ночи"
        }
    }

    private var title: String {
        let name = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? greeting : "\(greeting), \(name)"
    }

    private var subtitle: String {
        let count = store.activeTasks.count
        if count == 0 {
            return "Список дел пуст. Самое время поставить новую цель."
        }
        return "Дел в списке: \(count). Начнём с главного."
    }

    private var upcoming: [PersonalTask] {
        Array(store.activeTasks.prefix(4))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    header
                    statsRow
                    tasksCard
                    habitsCard
                    WeekFocusCard()
                    quoteCard
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
            .sheet(isPresented: $showingSettings) {
                SettingsView()
            }
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text(Date().formatted(.dateTime.weekday(.wide).day().month(.wide).locale(AppTheme.locale)).uppercased())
                    .font(.caption2.weight(.bold))
                    .tracking(1.4)
                    .foregroundStyle(AppTheme.secondary)

                Text(title)
                    .font(.system(size: 30, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Text(subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
            }

            Spacer()

            Button {
                showingSettings = true
            } label: {
                Image(systemName: "gearshape.fill")
                    .font(.headline)
                    .foregroundStyle(AppTheme.accent)
                    .padding(10)
                    .background(AppTheme.card)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var statsRow: some View {
        let doneToday = store.tasksDoneToday
        let left = store.activeTasks.count
        let taskProgress: Double = (doneToday + left) == 0 ? 0 : Double(doneToday) / Double(doneToday + left)
        let habitProgress: Double = store.habits.isEmpty ? 0 : Double(store.habitsDoneToday) / Double(store.habits.count)
        let focus = store.focusMinutes(on: Date())

        return HStack(spacing: 12) {
            StatCard(
                title: "Сделано",
                value: "\(doneToday)",
                icon: "checkmark.circle.fill",
                progress: taskProgress
            )

            StatCard(
                title: "Привычки",
                value: "\(store.habitsDoneToday)/\(store.habits.count)",
                icon: "flame.fill",
                progress: habitProgress
            )

            StatCard(
                title: "Фокус",
                value: "\(focus) мин",
                icon: "timer",
                progress: Double(focus) / 60
            )
        }
    }

    private var tasksCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Ближайшие задачи", actionTitle: "Все") {
                selectedTab = 1
            }

            if upcoming.isEmpty {
                EmptyState(
                    icon: "checkmark.circle",
                    title: "Пока нет задач",
                    subtitle: "Добавь первое дело на сегодня."
                )
            } else {
                ForEach(upcoming) { task in
                    TaskMiniRow(task: task)
                }
            }
        }
        .cardStyle()
    }

    private var habitsCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Привычки сегодня", actionTitle: "Все") {
                selectedTab = 3
            }

            if store.habits.isEmpty {
                EmptyState(
                    icon: "repeat",
                    title: "Нет привычек",
                    subtitle: "Добавь привычку на вкладке «Привычки»."
                )
            } else {
                ForEach(store.habits.prefix(4)) { habit in
                    HabitMiniRow(habit: habit)
                }
            }
        }
        .cardStyle()
    }

    private var quoteCard: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkles")
                .font(.title2)
                .foregroundStyle(AppTheme.accent)

            VStack(alignment: .leading, spacing: 3) {
                Text("Мысль дня")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)

                Text(Quotes.today())
                    .font(.caption)
                    .foregroundStyle(AppTheme.secondary)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.soft)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct TaskMiniRow: View {
    @EnvironmentObject private var store: AppStore
    let task: PersonalTask

    private var isOverdue: Bool {
        guard let due = task.dueDate else { return false }
        return !task.isDone && due < Date()
    }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation { store.toggleTask(task.id) }
                Haptics.tap()
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(task.isDone ? Color.green : task.priority.color)
            }
            .buttonStyle(.plain)

            Text(task.title)
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)

            Spacer()

            if let due = task.dueDate {
                Text(dueLabel(due))
                    .font(.caption2)
                    .foregroundStyle(isOverdue ? Color.red : AppTheme.secondary)
            }
        }
    }
}

struct HabitMiniRow: View {
    @EnvironmentObject private var store: AppStore
    let habit: PersonalHabit

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation { store.toggleHabit(habit.id) }
                Haptics.tap()
            } label: {
                Image(systemName: habit.isDoneToday ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(habit.isDoneToday ? Color.green : AppTheme.accent)
            }
            .buttonStyle(.plain)

            Text(habit.title)
                .font(.subheadline)
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)

            Spacer()

            if habit.streak > 0 {
                Label("\(habit.streak)", systemImage: "flame.fill")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Color.orange)
            }
        }
    }
}

// MARK: - TASKS

enum TaskFilter: String, CaseIterable, Identifiable {
    case active
    case done
    case all

    var id: String { rawValue }

    var title: String {
        switch self {
        case .active: return "Активные"
        case .done: return "Выполнены"
        case .all: return "Все"
        }
    }
}

struct TaskEditorTarget: Identifiable {
    let id = UUID()
    let task: PersonalTask?
}

struct TasksView: View {

    @EnvironmentObject private var store: AppStore
    @State private var filter: TaskFilter = .active
    @State private var query = ""
    @State private var editor: TaskEditorTarget?

    private var visibleTasks: [PersonalTask] {
        let finished = store.tasks.filter { $0.isDone }.sorted { (a: PersonalTask, b: PersonalTask) -> Bool in
            (a.completedAt ?? Date.distantPast) > (b.completedAt ?? Date.distantPast)
        }

        let base: [PersonalTask]
        switch filter {
        case .active: base = store.activeTasks
        case .done: base = finished
        case .all: base = store.activeTasks + finished
        }

        if query.isEmpty { return base }
        return base.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Picker("Фильтр", selection: $filter) {
                        ForEach(TaskFilter.allCases) { f in
                            Text(f.title).tag(f)
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                }

                if visibleTasks.isEmpty {
                    Section {
                        EmptyState(
                            icon: "checkmark.circle",
                            title: filter == .done ? "Пока ничего не выполнено" : "Список пуст",
                            subtitle: "Нажми «+», чтобы добавить задачу."
                        )
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    }
                } else {
                    Section {
                        ForEach(visibleTasks) { task in
                            TaskRow(task: task) {
                                editor = TaskEditorTarget(task: task)
                            }
                            .listRowBackground(AppTheme.card)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation { store.deleteTask(task.id) }
                                } label: {
                                    Label("Удалить", systemImage: "trash")
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: true) {
                                Button {
                                    withAnimation { store.toggleTask(task.id) }
                                } label: {
                                    Label(task.isDone ? "Вернуть" : "Готово", systemImage: "checkmark")
                                }
                                .tint(Color.green)
                            }
                        }
                    } header: {
                        Text("\(visibleTasks.count) шт.")
                            .foregroundStyle(AppTheme.secondary)
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Задачи")
            .searchable(text: $query, prompt: "Поиск задач")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editor = TaskEditorTarget(task: nil)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(item: $editor) { target in
                TaskEditorView(existing: target.task)
                    .presentationDetents([.medium, .large])
            }
        }
    }
}

struct TaskRow: View {
    @EnvironmentObject private var store: AppStore
    let task: PersonalTask
    let onEdit: () -> Void

    private var isOverdue: Bool {
        guard let due = task.dueDate else { return false }
        return !task.isDone && due < Date()
    }

    var body: some View {
        HStack(spacing: 12) {
            Button {
                withAnimation { store.toggleTask(task.id) }
                Haptics.tap()
            } label: {
                Image(systemName: task.isDone ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(task.isDone ? Color.green : task.priority.color)
            }
            .buttonStyle(.plain)

            VStack(alignment: .leading, spacing: 4) {
                Text(task.title)
                    .font(.body)
                    .strikethrough(task.isDone)
                    .foregroundStyle(task.isDone ? AppTheme.secondary : AppTheme.ink)

                HStack(spacing: 6) {
                    Circle()
                        .fill(task.priority.color)
                        .frame(width: 7, height: 7)

                    Text(task.priority.title)
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)

                    if let due = task.dueDate {
                        Text("· " + dueLabel(due))
                            .font(.caption)
                            .foregroundStyle(isOverdue ? Color.red : AppTheme.secondary)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture(perform: onEdit)
        }
        .padding(.vertical, 4)
    }
}

struct TaskEditorView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    private let existing: PersonalTask?

    @State private var title: String
    @State private var priority: TaskPriority
    @State private var hasDue: Bool
    @State private var due: Date
    @FocusState private var titleFocused: Bool

    init(existing: PersonalTask?) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _priority = State(initialValue: existing?.priority ?? .medium)
        _hasDue = State(initialValue: existing?.dueDate != nil)
        _due = State(initialValue: existing?.dueDate ?? Date().addingTimeInterval(3600))
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Что нужно сделать?", text: $title)
                        .focused($titleFocused)
                        .foregroundStyle(AppTheme.ink)
                } header: {
                    Text("Задача")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)

                Section {
                    Picker("Приоритет", selection: $priority) {
                        ForEach(TaskPriority.allCases) { p in
                            Text(p.title).tag(p)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Приоритет")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)

                Section {
                    Toggle("Срок выполнения", isOn: $hasDue.animation())
                        .foregroundStyle(AppTheme.ink)

                    if hasDue {
                        DatePicker("Дата и время", selection: $due)
                            .foregroundStyle(AppTheme.ink)
                    }
                } header: {
                    Text("Срок")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Новая задача" : "Изменить задачу")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(trimmedTitle.isEmpty)
                }
            }
            .onAppear {
                if existing == nil { titleFocused = true }
            }
        }
    }

    private func save() {
        let text = trimmedTitle
        guard !text.isEmpty else { return }

        if var task = existing {
            task.title = text
            task.priority = priority
            task.dueDate = hasDue ? due : nil
            store.updateTask(task)
        } else {
            store.addTask(PersonalTask(title: text, priority: priority, dueDate: hasDue ? due : nil))
        }

        Haptics.success()
        dismiss()
    }
}

// MARK: - NOTES

struct NotesView: View {

    @EnvironmentObject private var store: AppStore
    @State private var path: [UUID] = []
    @State private var query = ""

    private var visibleNotes: [PersonalNote] {
        let all = store.sortedNotes
        if query.isEmpty { return all }
        return all.filter {
            $0.title.localizedCaseInsensitiveContains(query) || $0.body.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            List {
                if visibleNotes.isEmpty {
                    EmptyState(
                        icon: "note.text",
                        title: query.isEmpty ? "Заметок пока нет" : "Ничего не найдено",
                        subtitle: "Сохраняй идеи, мысли и важную информацию."
                    )
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                } else {
                    ForEach(visibleNotes) { note in
                        NavigationLink(value: note.id) {
                            NoteRow(note: note)
                        }
                        .listRowBackground(AppTheme.card)
                        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                            Button(role: .destructive) {
                                withAnimation { store.deleteNote(note.id) }
                            } label: {
                                Label("Удалить", systemImage: "trash")
                            }
                        }
                        .swipeActions(edge: .leading) {
                            Button {
                                withAnimation { store.togglePin(note.id) }
                            } label: {
                                Label(note.isPinned ? "Открепить" : "Закрепить", systemImage: "pin")
                            }
                            .tint(Color.orange)
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Заметки")
            .searchable(text: $query, prompt: "Поиск заметок")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        let id = store.addNote()
                        path.append(id)
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.title3)
                    }
                }
            }
            .navigationDestination(for: UUID.self) { id in
                NoteEditorView(noteID: id)
            }
        }
    }
}

struct NoteRow: View {
    let note: PersonalNote

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                if note.isPinned {
                    Image(systemName: "pin.fill")
                        .font(.caption)
                        .foregroundStyle(Color.orange)
                }

                Text(note.title.isEmpty ? "Без названия" : note.title)
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                    .lineLimit(1)
            }

            if !note.body.isEmpty {
                Text(note.body)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
                    .lineLimit(2)
            }

            Text(note.updatedAt.formatted(.dateTime.day().month(.abbreviated).hour().minute().locale(AppTheme.locale)))
                .font(.caption2)
                .foregroundStyle(AppTheme.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct NoteEditorView: View {

    @EnvironmentObject private var store: AppStore
    let noteID: UUID

    @State private var title = ""
    @State private var text = ""
    @State private var loaded = false
    @FocusState private var titleFocused: Bool

    private var note: PersonalNote? {
        store.notes.first(where: { $0.id == noteID })
    }

    var body: some View {
        VStack(spacing: 0) {
            TextField("Заголовок", text: $title)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.ink)
                .focused($titleFocused)
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 8)

            Divider()
                .padding(.horizontal, 20)

            TextEditor(text: $text)
                .scrollContentBackground(.hidden)
                .foregroundStyle(AppTheme.ink)
                .padding(.horizontal, 15)
                .padding(.top, 8)
        }
        .background(AppTheme.background.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    store.togglePin(noteID)
                } label: {
                    Image(systemName: (note?.isPinned ?? false) ? "pin.fill" : "pin")
                }
            }
        }
        .onAppear {
            if !loaded {
                title = note?.title ?? ""
                text = note?.body ?? ""
                loaded = true
                if title.isEmpty && text.isEmpty { titleFocused = true }
            }
        }
        .onChange(of: title) { _ in commit() }
.onChange(of: text) { _ in commit() }
        .onDisappear {
            commit()
            let empty = title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            if empty { store.deleteNote(noteID) }
        }
    }

    private func commit() {
        guard loaded else { return }
        store.updateNote(noteID, title: title, body: text)
    }
}

// MARK: - HABITS

struct HabitEditorTarget: Identifiable {
    let id = UUID()
    let habit: PersonalHabit?
}

struct HabitsView: View {

    @EnvironmentObject private var store: AppStore
    @State private var editor: HabitEditorTarget?

    private var progress: Double {
        store.habits.isEmpty ? 0 : Double(store.habitsDoneToday) / Double(store.habits.count)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    summaryCard
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 4, leading: 0, bottom: 4, trailing: 0))
                        .listRowSeparator(.hidden)
                }

                Section {
                    if store.habits.isEmpty {
                        EmptyState(
                            icon: "repeat",
                            title: "Привычек пока нет",
                            subtitle: "Нажми «+», чтобы добавить первую."
                        )
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                    } else {
                        ForEach(store.habits) { habit in
                            HabitRow(habit: habit) {
                                editor = HabitEditorTarget(habit: habit)
                            }
                            .listRowBackground(AppTheme.card)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    withAnimation { store.deleteHabit(habit.id) }
                                } label: {
                                    Label("Удалить", systemImage: "trash")
                                }
                            }
                        }
                    }
                } header: {
                    Text("Мои привычки")
                        .foregroundStyle(AppTheme.secondary)
                }
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Привычки")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        editor = HabitEditorTarget(habit: nil)
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                    }
                }
            }
            .sheet(item: $editor) { target in
                HabitEditorView(existing: target.habit)
                    .presentationDetents([.medium, .large])
            }
        }
    }

    private var summaryCard: some View {
        HStack(spacing: 18) {
            ZStack {
                ProgressRing(progress: progress, lineWidth: 10)

                Text("\(Int(progress * 100))%")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
            }
            .frame(width: 84, height: 84)

            VStack(alignment: .leading, spacing: 5) {
                Text("Твой прогресс сегодня")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)

                Text("Выполнено \(store.habitsDoneToday) из \(store.habits.count)")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)
            }

            Spacer()
        }
        .cardStyle()
    }
}

struct WeekDots: View {
    let habit: PersonalHabit

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<7, id: \.self) { i in
                Circle()
                    .fill(habit.isDone(on: DayKey.make(DayKey.offset(i - 6))) ? AppTheme.accent : AppTheme.line)
                    .frame(width: 7, height: 7)
            }
        }
    }
}

struct HabitRow: View {
    @EnvironmentObject private var store: AppStore
    let habit: PersonalHabit
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(AppTheme.soft)

                Image(systemName: habit.icon)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.accent)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 5) {
                Text(habit.title)
                    .font(.body.weight(.medium))
                    .foregroundStyle(AppTheme.ink)

                HStack(spacing: 10) {
                    WeekDots(habit: habit)

                    if habit.streak > 0 {
                        Label("\(habit.streak)", systemImage: "flame.fill")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(Color.orange)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture(perform: onEdit)

            Button {
                withAnimation { store.toggleHabit(habit.id) }
                Haptics.tap()
            } label: {
                Image(systemName: habit.isDoneToday ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(habit.isDoneToday ? Color.green : AppTheme.accent)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}

struct HabitEditorView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore

    private let existing: PersonalHabit?

    @State private var title: String
    @State private var icon: String

    private let icons: [String] = [
        "star.fill", "book.fill", "figure.run", "drop.fill", "lightbulb.fill", "heart.fill",
        "moon.fill", "cup.and.saucer.fill", "leaf.fill", "pencil", "music.note", "bed.double.fill"
    ]

    init(existing: PersonalHabit?) {
        self.existing = existing
        _title = State(initialValue: existing?.title ?? "")
        _icon = State(initialValue: existing?.icon ?? "star.fill")
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Например, зарядка", text: $title)
                        .foregroundStyle(AppTheme.ink)
                } header: {
                    Text("Название")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)

                Section {
                    VStack(spacing: 14) {
                        ForEach(0..<2, id: \.self) { row in
                            HStack(spacing: 14) {
                                ForEach(0..<6, id: \.self) { col in
                                    let index = row * 6 + col
                                    if index < icons.count {
                                        let name = icons[index]
                                        Button {
                                            icon = name
                                        } label: {
                                            Image(systemName: name)
                                                .font(.title3)
                                                .foregroundStyle(icon == name ? Color.white : AppTheme.accent)
                                                .frame(width: 42, height: 42)
                                                .background(icon == name ? AppTheme.accentFill : AppTheme.soft)
                                                .clipShape(Circle())
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical, 6)
                } header: {
                    Text("Иконка")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle(existing == nil ? "Новая привычка" : "Изменить привычку")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Сохранить") { save() }
                        .disabled(trimmedTitle.isEmpty)
                }
            }
        }
    }

    private func save() {
        let text = trimmedTitle
        guard !text.isEmpty else { return }

        if var habit = existing {
            habit.title = text
            habit.icon = icon
            store.updateHabit(habit)
        } else {
            store.addHabit(PersonalHabit(title: text, icon: icon))
        }

        Haptics.success()
        dismiss()
    }
}

// MARK: - FOCUS TIMER

struct FocusView: View {

    @EnvironmentObject private var store: AppStore
    @AppStorage("focusMinutes") private var chosenMinutes = 25

    @State private var isRunning = false
    @State private var endDate: Date? = nil
    @State private var remaining: TimeInterval = 25 * 60
    @State private var sessionTotal: TimeInterval = 25 * 60
    @State private var now = Date()
    @State private var synced = false
    @State private var justFinished = false

    private let ticker = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    private var timeLeft: TimeInterval {
        if isRunning, let end = endDate {
            return max(0, end.timeIntervalSince(now))
        }
        return remaining
    }

    private var timeString: String {
        let total = Int(ceil(timeLeft))
        return String(format: "%02d:%02d", total / 60, total % 60)
    }

    private var ringProgress: Double {
        sessionTotal > 0 ? timeLeft / sessionTotal : 0
    }

    private var primaryTitle: String {
        if isRunning { return "Пауза" }
        return remaining < sessionTotal ? "Продолжить" : "Начать"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {

                    VStack(spacing: 6) {
                        Text("Время для себя")
                            .font(.system(size: 26, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.ink)

                        Text(justFinished ? "Сессия завершена — отличная работа!" : "Сосредоточься на одном важном деле.")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.secondary)
                            .multilineTextAlignment(.center)
                    }

                    durationChips

                    ZStack {
                        ProgressRing(progress: ringProgress, lineWidth: 16)

                        VStack(spacing: 4) {
                            Text(timeString)
                                .font(.system(size: 56, weight: .light, design: .rounded))
                                .monospacedDigit()
                                .foregroundStyle(AppTheme.ink)

                            Text(isRunning ? "идёт фокус" : "готов к старту")
                                .font(.caption)
                                .foregroundStyle(AppTheme.secondary)
                        }
                    }
                    .frame(width: 270, height: 270)

                    controls

                    todayCard

                    WeekFocusCard()
                }
                .padding(.horizontal, 18)
                .padding(.top, 12)
                .padding(.bottom, 30)
            }
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Фокус")
            .navigationBarTitleDisplayMode(.inline)
            .onAppear {
                if !synced && !isRunning && endDate == nil {
                    remaining = Double(chosenMinutes) * 60
                    sessionTotal = remaining
                    synced = true
                }
            }
            .onReceive(ticker) { date in
                now = date
                if isRunning, let end = endDate, date >= end {
                    finish()
                }
            }
        }
    }

    private var durationChips: some View {
        HStack(spacing: 10) {
            ForEach([15, 25, 45, 60], id: \.self) { minutes in
                Button {
                    setMinutes(minutes)
                } label: {
                    Text("\(minutes) мин")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(chosenMinutes == minutes ? Color.white : AppTheme.ink)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .background(chosenMinutes == minutes ? AppTheme.accentFill : AppTheme.card)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .disabled(isRunning)
            }
        }
    }

    private var controls: some View {
        HStack(spacing: 14) {
            Button {
                if isRunning { pause() } else { start() }
            } label: {
                Label(primaryTitle, systemImage: isRunning ? "pause.fill" : "play.fill")
                    .font(.headline)
                    .foregroundStyle(Color.white)
                    .padding(.horizontal, 30)
                    .padding(.vertical, 15)
                    .background(AppTheme.accentFill)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)

            Button {
                reset()
            } label: {
                Image(systemName: "arrow.counterclockwise")
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                    .padding(16)
                    .background(AppTheme.card)
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
        }
    }

    private var todayCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "flame.fill")
                .font(.title2)
                .foregroundStyle(Color.orange)

            VStack(alignment: .leading, spacing: 3) {
                Text("Сегодня в фокусе")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.secondary)

                Text("\(store.focusMinutes(on: Date())) мин")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.ink)
            }

            Spacer()
        }
        .cardStyle()
    }

    private func setMinutes(_ minutes: Int) {
        guard !isRunning else { return }
        chosenMinutes = minutes
        remaining = Double(minutes) * 60
        sessionTotal = remaining
        justFinished = false
        Haptics.tap()
    }

    private func start() {
        if remaining <= 0 {
            remaining = Double(chosenMinutes) * 60
            sessionTotal = remaining
        }
        justFinished = false
        now = Date()
        endDate = now.addingTimeInterval(remaining)
        isRunning = true
        UIApplication.shared.isIdleTimerDisabled = true
        FocusNotifier.schedule(after: remaining)
        Haptics.tap()
    }

    private func pause() {
        remaining = timeLeft
        isRunning = false
        endDate = nil
        UIApplication.shared.isIdleTimerDisabled = false
        FocusNotifier.cancel()
        Haptics.tap()
    }

    private func reset() {
        isRunning = false
        endDate = nil
        remaining = Double(chosenMinutes) * 60
        sessionTotal = remaining
        justFinished = false
        UIApplication.shared.isIdleTimerDisabled = false
        FocusNotifier.cancel()
        Haptics.tap()
    }

    private func finish() {
        let minutes = Int((sessionTotal / 60).rounded())
        isRunning = false
        endDate = nil
        remaining = Double(chosenMinutes) * 60
        sessionTotal = remaining
        justFinished = true
        UIApplication.shared.isIdleTimerDisabled = false
        store.addFocus(minutes: minutes)
        Haptics.success()
    }
}

// MARK: - SETTINGS

struct SettingsView: View {

    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var store: AppStore
    @AppStorage("userName") private var userName = ""
    @AppStorage("appearance") private var appearance = 0
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Как тебя зовут?", text: $userName)
                        .foregroundStyle(AppTheme.ink)
                } header: {
                    Text("Профиль")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)

                Section {
                    Picker("Тема", selection: $appearance) {
                        Text("Системная").tag(0)
                        Text("Светлая").tag(1)
                        Text("Тёмная").tag(2)
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Оформление")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)

                Section {
                    Button("Удалить все данные", role: .destructive) {
                        confirmReset = true
                    }
                } header: {
                    Text("Данные")
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(AppTheme.card)

                Section {
                    Text("XTool Personal · версия 2.0")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.secondary)
                }
                .listRowBackground(Color.clear)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Настройки")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Готово") { dismiss() }
                }
            }
            .confirmationDialog(
                "Удалить все задачи, заметки и историю привычек?",
                isPresented: $confirmReset,
                titleVisibility: .visible
            ) {
                Button("Удалить всё", role: .destructive) {
                    store.resetAll()
                }
                Button("Отмена", role: .cancel) {}
            }
        }
    }
}