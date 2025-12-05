//
//  CommentsControllerTests.swift
//  Catchup
//
//  Created by Nick Jitjang on 12/5/25.
//

import XCTest
import FirebaseCore
import FirebaseAuth
@testable import Catchup

@MainActor
final class CommentsControllerTests: XCTestCase {
    
    override class func setUp() {
        super.setUp()
        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }
    
    // Helper to build a dummy answer
    private func makeAnswerDoc() -> AnswerDoc {
        AnswerDoc(
            id: "answer_\(UUID().uuidString)",
            promptText: "What are you grateful for?",
            category: "gratitude",
            authorUid: "author_uid",
            name: "Author",
            photoURL: nil,
            text: "An answer",
            createdAt: Date(),
            recipients: []
        )
    }
    
    
    // MARK: - start / stop
    
    func testStartThenStop_doesNotCrash() {
        let controller = CommentsController(answer: makeAnswerDoc())
        
        // First start should create a stream task
        controller.start()
        
        // Second start should hit `guard streamTask == nil` and return
        controller.start()
        
        // Stop cancels and nils the task
        controller.stop()
        
        // Second stop should be a no-op
        controller.stop()
        
        // We don't assert on comments (stream may or may not have yielded),
        // main thing is: no crash, no runtime error.
        XCTAssertTrue(controller.comments.isEmpty)
    }
    
    // MARK: - sendComment
    
    func testSendComment_withEmptyTextDoesNothing() async {
        let controller = CommentsController(answer: makeAnswerDoc())
        controller.newText = "   \n  "  // whitespace only
        
        await controller.sendComment()
        
        // Guard on trimmed.isEmpty should fire → no changes, no crash
        XCTAssertEqual(controller.newText, "   \n  ")
        XCTAssertTrue(controller.comments.isEmpty)
    }
}
