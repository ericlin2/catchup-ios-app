# 🎉 Catchup  
*Deepen relationships through meaningful daily questions.*


---

## 📌 Overview  

**Catchup** is a social Q&A app designed to spark deeper, more intentional friendships.  
Every day at 9 AM, all users receive a new set of reflective questions in many categories, and they can respond, react, and read answers privately within their trusted circle. This app is intended to bring friends, families, and couples closer together during the age of isolation and loneliness from social media influence.

This app was built as part of **CMU 67-443: Mobile Application Development** and emphasizes thoughtful mobile-design, maintainable architecture, and Firebase-backed real-time features.

---
# 💡 Ideation

### 1. Is there an identifiable need for this app?
Today’s social media is fast, loud, and designed for quick interactions. People scroll through short videos, posts, and send brief reactions. However, they rarely slow down for real conversations. Because of this, many friendships start to feel shallow, even though people are “talking” all the time. The deep, meaningful conversations that usually happen when friends hang out in person often get lost in the pace of online communication, and with the world feeling more "connected" than ever, people feel less need to actually hangout.

College students, in particular, are suffering with this problem. They have busy schedules, different friend groups, and physical distance from home, making it even harder to stay emotionally connected. As a result, there is a clear need for a simple, low-pressure way to spark deeper conversations and keep friendships strong.

### 2. Has the team built an app that meets that need? 
Catchup is built around the idea that meaningful friendships grow when people share more than surface-level updates. The app sends multiple thoughtful questions or prompts to everyone each day, giving friends, families, and couples an easy way to reflect, open up, and learn something real about each other. With mutliple categories and questions to select from, people can choose the "deepness" of the questions they want to answer, and select the appropriate audience for their answer. Instead of endless scrolling, users get a focused space where they can answer honestly, react to each other’s responses, and build a habit of deeper connection.

By slowing down the fast-pace social media and encouraging meaningful reflection, Catchup helps people reconnect in a way that feels more personal and genuine, even when they can’t hangout in-person.

### 3. How much value do you believe this app provide its target audience?  
The app adds value to its target audience by:

- Encouraging reflection and vulnerability in a way typical social platforms do not

- Strengthening friendships through shared daily questions & reflections prompts

- Helping users learn new things about each other that wouldn’t come up in normal chats

- Providing a space that feels more personal and private than mainstream social media

- Supporting connection even when friends and families live far apart or have conflicting schedules

### 4. Are there opportunities growth/further development? (Future Implementations)
There are several features that we did not get the chance to implment and serveral monetization strategy that Catchup could grow to increase engagement and long-term value for users. Some features that we didn't get to within the scope of the course are:

- Mini Social Games:
Simple, low-stakes activities like “Guess whose answer this is”, “Two truths and a lie”, or “Today’s challenge” could make the platform more playful while still encouraging reflection and connection.

- Richer Media Sharing (Photos, Songs, Memories):
Allowing users to attach photos, voice notes, or favorite songs (linked with spotify) to their answers would give them more creative ways to express themselves and share meaningful context.

- Email Verification & Password Reset: Email verification and password reset would make our user flow more complete. However, email verification is turned off for the ease of user creation for now. Password reset was out of scope of our current implementation, but it should be implemented for the full version if this app were to be publicly released. 

Some potential next steps for growth and monetiziation include:

- Year-End Review:
A personalized recap that highlights users’ most meaningful answers, shared moments with friends, and streak milestones (similar to Spotify Wrapped). This feature could reinforce reflection and provide a sense of progress over the year.

- Couple- or Relationship-Specific Mode:
A tailored experience for close partners or best friends, offering prompts focused on communication, emotional understanding, and shared memories (similar to Between).

- Paid Subscriptions & Streak Renewal:
Premium options such as renewing missed streaks, unlocking advanced categories, or accessing extra “deep dive” prompts could provide both user value and a sustainable monetization model (similar to Snapchat).

---
# ✨ Features Highlight (Design)
### Daily Deep Questions  
- Automatic daily question push notifications (at 9AM)
- Feed of answers from friends & sent answers
- Rich question categories (Self-Reflection, Relationships, Gratitude, etc.)

### Answers & Reactions  
- Send answer by selection which friends can see your answer (they will also see each other reactions and comments)
- Real-time emoji reactions visible to all recipients 
- Vertical reels-style answer browsing
- Comments that are visible to all friends that recieved the answer

### Friends & Streaks
- Add friends via username search  
- App-wide streak (each user has a streak when they answer a question each day)
- Friend streak (each user has a streak with each of their friend that increments when one of the friend answers for each day)

### Push Notifications  
- Local notifications for:  
  - Friend requests
  - New answers received
- Push notifications for:
  - New questions at 9AM
  - Streak reminder at 9PM (canceled if user has already answered at least one question for the day)

---

# 🔧 Technical
## Project Structure  
**Catchup**

- **Controllers** → Handle state + business logic (using reactive programming)
- **Models** → Codable Firestore schema objects  
- **Repositories** → Firebase data access & update (interact with controllers)
- **Routing** → For controlling the navigation bar
- **Services** → Handle different processing logic for initializing Firebase, calculating streak, notification, and prompt logic
- **Views** → SwiftUI view files divided into subsections for their page


**CatchupTests**

- **ControllerTests** → Controller Test files
- **ModelTests** → Test the model files and their associated repository firebase files
- **ServiceTests** → Test the services logic to their expected behavior

## Firebase & API
This app relies on using FireStore, FirebaseAuth, and FirebaseStorage to handle storing information for the app. The Auth handles login and registering user with their email (no email verification is enabled for ease of creating new users). FirebaseStorage is used to store profile pictures for the users.

### Question Bank Design Decision
Originally, we planned to have the questions be fetched via an API call to our LLM implementation linked here: [GitHub](https://github.com/intchrkl/67443-mobile-app-dev). This would go well with the flow of the app as the API can fetch for a new question that goes live at 9AM everyday along with the push notification.

However, we decided not to move on with this as the API call is very ineffective in which it often gives duplicated question, and the cost of the API call would go up everytime if we were to give a list of existing questions. Thus, we decide to prefetch a large question bank (generated via LLM) into our firebase and use that as our questions bank for the users. We decided repeating questions once in a while is acceptable since new users may want to answer questions that have already been used.

## Testing
In order to run the tests, make sure to follow the following procedure to ensure that test suites run properly. If there is any problems, please contact the team members.

**Before running the tests**, make sure that you opened the simulator and log in as one of the users. The firebase is set up so that only logged in user has read and write access. Failure to do so will result in some test cases that test the firebase logic failing.

**To run the tests**, navigate to the xcode bar on the top left. Click **Product->Tests**. The tests should run which can be view on the test page.

![Test page](Images/test_view.png)

**To see coverage**, navigate to the report navigator bar, and click on the coverage of the latest test run.

![cov](Images/test_cov.png)

**If the testing did not work**, follow the following steps:

1. Make sure that SchemeCatchup.xctestplan exists in the CatchupTests folder. If it does not, follow the 2nd step and use the plus button to create a new scheme (plus button is in the bottom left of the test plan section in the photo)
2. Navigate to Product -> Scheme -> Edit Scheme and you should see the SchemeCatchup set up like the following picture 
![Scheme image](Images/scheme.png)
3. Click on SchemeCatchup and make sure it is targeting the tests. If not, click on choose target (top right) and there should be "CatchupTests" that should be selected. 
![Scheme setup](Images/target.png)

##Test Coverage explanation (IMPORTANT)

Below are the screenshots of the test coverage and testing ran on our machine:

![Test ran](Images/test_ran.png)
![Test cov1](Images/test_cov1.png)
![Test cov2](Images/test_cov2.png)

As observed from the above image, we can see that most of the files that are not view files have around 80%+ test coverage. However, there are a few notable exceptions that we can't fully test with the current testing setup.

1. SentAnswersController, ReceivedAnswersController, NotificationController, CommentController, HomeController 
	* These controllers have a low to 0% test coverage due to the way the code was structured. These controllers relies on a live Firebase stream that runs continuously and updates reactively. XCTest runs tests in parallel, so the long-lived async task inside start() conflicts with the test environment and causes crashes like SIGABRT. Since the behavior depends on real-time streaming and the main actor, it cannot be reliably unit tested without major refactoring.
2. PromptService, StorageService, FirestorePromptService
	* These two test files are used to call Firestore to upload image or download prompt from Firebase. It is not possible to replicate the testing (except for FirestorePromptService which we can paritally test out) nor it is needed to test as it is a given Firebase function.
3. AccountSettingsController
	* This is a debugging file intended for the grader, which is not suppsoed to be included in the real-code.
4. AuthController
	* This controller interacts with FirebaseAuth to implement signing up, signing in, and logged all features. It is not possible to get high coverage and it uses the built in FirebaseAuth functions.


The team tried their best to get as high coverage as possible, but there are certain limitations as addressed above. Some controllers and repositories files also exhibit some behavior similar to 1. and 2. which make them have lower coverage than desired in the ~60-80% range.

---

# 🚀 Getting Started

### 1. Clone the repo  
```bash
git clone https://github.com/nickjj19/catchup.git
```
### 2. Run the app on a simulator and create an account / log in to an existing user
Here are some users that the testers are encouraged to use for testing out the main features of the app (apart from signing up / adding friends). Format: (email : password)

- johnpork@gmail.com : johnpork
- ericlin@gmail.com : ericlin
- janepork@gmail.com : janepork
- tester2@gmail.com : tester2

The app is originally tested on the Iphone 17 pro simulator.

### 3. Explore the app!

Note: Dark mode is not fully supported yet. For the best experience, please switch to Light Mode.”

## Notes on the features of the App (revisit this to test out indiviudal features)

The app is divided into homepage, sent answer page, received answer page, and profile as seen in the navigation bar at the bottom.

- Homepage
	- Add Friend: The user can add friend at the top right with the add friend icon by searching up their username. There is a feedback for when no user is found and when user tries to add a friend that is already their friend.
	- Notification: There is a local notification tab at the top right (which will have a red icon when there is incoming notification). This page includes friend request notification and a notification for when a friend of the user send them a new answer. The user can accept/decline friend request here. The notifications for received answer are automatically cleared when the user exits the page instead of having to click on each one to clear them out. Alternatively, the user can click on the notification to see the receivedanswer page.
	- Answer Banner: There is a banner at the top which indicates the most recent response a user received from their friend. The heart emoji doesn't do anything at the moment. 
	- Answering questions: The user can click on one of the categories to answer the prompt. The user can skip to a next question (although there is a chance of question duplication due to the limited size of the question lists we have loaded). The user can type their answer, select which friend(s) they want the answer to be visible to, and send the answer. 
- Sent Answer Page
	- The user can scroll through (reel style up-down) the answers they have sent to their friend. The background color is corresponded to the question-theme color. This page allow the user to see what reactions or comments they recieved from their friend(s).
- Received Answer Page
	- Similar to Sent Answer Page but for the answers user received from their friends. User can react/comment on the answers. 
	- There is a share button at the top right that will take a screenshot of the response, allowing the user to send a direct message to their friend(s) through a messaging app to chat about the response further (instead of implementing a chat feature in our app).
- Profile page
	- Profile banner: The user can see their profile banner which displays their profile picture, name, and username. It also indicates their "App wide streak".
	- Streak: App Wide streak is incremented by 1 when the user answers for each day. The Streak starts out at 0. If the user does not answer before midnight, the streak will reset **the next time** the user answers (back to 1). For example, John Doe has a app-wide streak of 2 as he answered on Monday and Tuesday which incremented his streak from 0->1->2. On Wednesday, he did not answer. When he comes back on Thursday, he sees that his streak is still 2, but as soon as he answers, it reset back to 1. Another example, if user had a streak of 1 with their friend on Monday, did not answer on Tuesday, and answered again on Wednesday, they would still see a streak of 1 as the streak resets back to 1 (it increments from 0->1 but since there is no cron job to reset the streak, 0 never shows up).
	- Profile settings: The user can click on the account banner or the account setting tab to edit their profile picture and information.
	- My Friends: The user can click on my friend to see the list of their friends and also the streaks they have with them. This streak is different from the App Wide streak in which it is increment by 1 **only if one of the friend answers** each day. For example, John Doe and John Pork has a friend streak of 3 because on Monday John Doe sent an answer to John Pork, Tuesday Pork sent to Doe, and Wednesday Pork sent to Doe and Doe sent to Pork. The reset logic is the same as app-wide streak. 
- Push Notifications
	- There are push notifications (app notification) that are sent out to the user at 9AM to remind them that a new question set is live and another at 9PM if the user did not answer for the day to remind them not to lose their streak. These notifications are schuduled to avoid the Apple Developer fees.
	- The 9AM notification is sent out everyday. The 9PM notification is canceled if the user has already answered for the day.
	- This can be seen through the "App Settings" tab on the profile section which is kept for bebugging purpose for the grader to see that push notification logic works. 
	- The notifcation is scheduled everytime a user logs in to their account. Thus, answering for the day, logging out, and logging back in will reset the 9PM notification again.
![noti](Images/noti9am.PNG)
![noti](Images/noti9pm.PNG)
