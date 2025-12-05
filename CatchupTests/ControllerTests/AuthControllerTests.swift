//
//  AuthControllerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseAuth
@testable import Catchup

// Simple mock that conforms to UsersRepositoryType but never hits Firestore.
final class MockUsersRepository: UsersRepositoryType {
    private(set) var usernameExistsCalled = false
    private(set) var createUserDocCalled = false
    var usernameExistsReturnValue: Bool = false

    func get(uid: String) async throws -> Catchup.User {
        throw NSError(domain: "Mock", code: 0, userInfo: nil)
    }

    func createUserDoc(_ user: Catchup.User) async throws {
        createUserDocCalled = true
    }

    func usernameExists(_ username: String) async throws -> Bool {
        usernameExistsCalled = true
        return usernameExistsReturnValue
    }
}

final class AuthControllerTests: XCTestCase {

    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    // MARK: - signUp

    @MainActor
    func testSignUp_withEmptyFields_setsErrorAndDoesNotCallRepo() async {
        let mockRepo = MockUsersRepository()
        let controller = AuthController(usersRepo: mockRepo)

        await controller.signUp(
            displayName: "",
            username: "nick",
            email: "fake@example.com",
            password: "password"
        )

        XCTAssertEqual(controller.errorMessage, "Fill all fields.")
        XCTAssertFalse(controller.isBusy, "isBusy should be false after returning")

        XCTAssertFalse(mockRepo.usernameExistsCalled, "Repo should not be called when fields are empty")
        XCTAssertFalse(mockRepo.createUserDocCalled)
    }

    @MainActor
    func testSignUp_withEmptyUsername_setsErrorAndDoesNotCallRepo() async {
        let mockRepo = MockUsersRepository()
        let controller = AuthController(usersRepo: mockRepo)

        await controller.signUp(
            displayName: "Nick",
            username: "",
            email: "fake@example.com",
            password: "password"
        )

        XCTAssertEqual(controller.errorMessage, "Fill all fields.")
        XCTAssertFalse(controller.isBusy)

        XCTAssertFalse(mockRepo.usernameExistsCalled)
        XCTAssertFalse(mockRepo.createUserDocCalled)
    }

    // MARK: - signIn

    /// We intentionally pass clearly invalid credentials to hit the error path.
    @MainActor
    func testSignIn_invalidCredentials_setsErrorMessage() async {
        let controller = AuthController()

        await controller.signIn(email: "not-an-email", password: "wrong")

        XCTAssertFalse(controller.isBusy, "isBusy should be false after signIn finishes")
        XCTAssertNotNil(controller.errorMessage, "Expected an error message for invalid credentials")
        XCTAssertFalse(controller.errorMessage!.isEmpty)
    }

}
