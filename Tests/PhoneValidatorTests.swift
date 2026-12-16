import Testing
@testable import ProductCatalog

struct PhoneValidatorTests {
    @Test(arguments: [
        "+79991234567",
        "89991234567",
        "+7 (999) 123-45-67",
        "8 (495) 123-45-67",
        "+7 812 123 45 67",
        "8-343-123-45-67"
    ])
    func acceptsRussianNumbers(_ phone: String) {
        #expect(PhoneValidator.isValid(phone))
    }

    @Test(arguments: ["", "+7", "123", "+7999123456", "899912345678"])
    func rejectsWrongLength(_ phone: String) {
        #expect(!PhoneValidator.isValid(phone))
    }

    @Test(arguments: ["+19991234567", "+77011234567", "87011234567", "+76001234567", "9991234567"])
    func rejectsWrongPrefix(_ phone: String) {
        #expect(!PhoneValidator.isValid(phone))
    }

    @Test(arguments: ["+7999abc4567", "+7 (999 123-45-67", "+7 999) 123-45-67", "8+9991234567", "+79991234567\n"])
    func rejectsInvalidCharactersAndFormatting(_ phone: String) {
        #expect(!PhoneValidator.isValid(phone))
    }
}
