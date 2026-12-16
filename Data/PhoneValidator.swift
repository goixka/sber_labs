import Foundation

enum PhoneValidator {
    static func isValid(_ phone: String) -> Bool {
        let prefix = #"^(?:\+7|8)[ -]?"#
        // У России и Казахстана общий код +7. Проверяем первую цифру кода зоны.
        let areaCode = #"(?:\([234589][0-9]{2}\)|[234589][0-9]{2})"#
        let number = #"[ -]?[0-9]{3}[ -]?[0-9]{2}[ -]?[0-9]{2}\z"#
        return phone.range(of: prefix + areaCode + number, options: .regularExpression) != nil
    }
}
