import SwiftUI
import PhotosUI
import ImageIO

struct ProfileView: View {
    let storage: LocalStorage
    let onLogout: () -> Void

    @State private var profile = Profile()
    @State private var phoneInput = ""
    @State private var photo: Image?
    @State private var selection: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var isLoaded = false
    @State private var confirmReset = false
    @State private var errorMessage: String?

    private var invalidPhone: Bool {
        !phoneInput.isEmpty && !PhoneValidator.isValid(phoneInput)
    }

    var body: some View {
        NavigationStack {
            Form {
                photoPicker
                Section("Личные данные") {
                    TextField("Имя", text: $profile.firstName)
                        .textContentType(.givenName)
                    TextField("Фамилия", text: $profile.lastName)
                        .textContentType(.familyName)
                    TextField("Номер телефона", text: $phoneInput)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                        .foregroundColor(invalidPhone ? .red : .primary)
                        .onChange(of: phoneInput) { value in
                            if !invalidPhone {
                                profile.phone = value
                            }
                        }
                    if invalidPhone {
                        Text("Номер не сохранён. Пример российского номера — +7 (999) 123-45-67.")
                            .font(.footnote)
                            .foregroundColor(.red)
                    }
                }
                Section("Заметки") {
                    TextEditor(text: $profile.notes)
                        .frame(minHeight: 180)
                        .accessibilityLabel("Заметки")
                }
            }
            .disabled(!isLoaded)
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Выйти", action: logout)
                        .disabled(isLoadingPhoto)
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(role: .destructive) {
                        confirmReset = true
                    } label: {
                        Label("Сбросить регистрацию", systemImage: "trash")
                    }
                }
            }
            .alert("Сбросить регистрацию?", isPresented: $confirmReset) {
                Button("Сбросить", role: .destructive, action: reset)
                Button("Отмена", role: .cancel) {}
            } message: {
                Text("Будут удалены учётная запись, профиль, фото, заметки и настройка сортировки.")
            }
            .alert("Ошибка", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(errorMessage ?? "")
            }
            .onAppear(perform: loadProfile)
            .onChange(of: profile, perform: profileChanged)
            .task(id: selection) {
                if let selection {
                    await choosePhoto(selection)
                }
            }
        }
    }

    private var photoPicker: some View {
        PhotosPicker(selection: $selection, matching: .images) {
            VStack(spacing: 8) {
                ZStack {
                    Circle().fill(Color.accentColor.opacity(0.1))
                    if isLoadingPhoto {
                        ProgressView()
                    } else if let photo {
                        photo.resizable().scaledToFill()
                    } else {
                        Text(profile.emoji).font(.system(size: 64))
                    }
                }
                .frame(width: 132, height: 132)
                .clipShape(Circle())
                Text(photo == nil ? "Выбрать фото" : "Сменить фото")
            }
            .frame(maxWidth: .infinity)
        }
        .disabled(isLoadingPhoto)
        .listRowBackground(Color.clear)
    }

    private func loadProfile() {
        guard !isLoaded else { return }
        do {
            profile = try storage.loadProfile()
            phoneInput = profile.phone
            isLoaded = true
            if let data = try storage.loadPhoto() {
                photo = try makeThumbnail(from: data)
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func profileChanged(_ updated: Profile) {
        guard isLoaded else { return }
        if updated.firstName.count > 20 || updated.lastName.count > 20 {
            profile.firstName = String(updated.firstName.prefix(20))
            profile.lastName = String(updated.lastName.prefix(20))
            return
        }
        do {
            try storage.saveProfile(updated)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func choosePhoto(_ item: PhotosPickerItem) async {
        isLoadingPhoto = true
        defer {
            isLoadingPhoto = false
            selection = nil
        }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                throw CocoaError(.fileReadCorruptFile)
            }
            guard !Task.isCancelled, isLoaded else { return }
            let newPhoto = try makeThumbnail(from: data)
            try storage.savePhoto(data)
            photo = newPhoto
        } catch {
            if !Task.isCancelled && isLoaded {
                errorMessage = "Не удалось загрузить фотографию. Попробуй выбрать другую."
            }
        }
    }

    // Для аватара достаточно миниатюры с учётом поворота фотографии.
    private func makeThumbnail(from data: Data) throws -> Image {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 512
        ]
        guard let source = CGImageSourceCreateWithData(data as CFData, nil),
              let thumbnail = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        return Image(decorative: thumbnail, scale: 1)
    }

    private func logout() {
        do {
            if isLoaded {
                try storage.saveProfile(profile)
            }
            onLogout()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func reset() {
        do {
            try storage.clear()
            isLoaded = false
            onLogout()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
