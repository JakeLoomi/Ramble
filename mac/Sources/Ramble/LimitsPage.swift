import RambleCore
import SwiftUI

struct LimitsPage: View {
    let figures: Usage.Figures
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(T("Limits")).title()
            Text(T("Ramble is free for up to 4 hours of talking or 200 recordings a day. That's plenty for most people.")).note(14)
                .padding(.top, 8).padding(.bottom, 20)
            ScrollView {
                VStack(spacing: 12) {
                    HStack(spacing: 12) {
                        minutes(T("This hour"), left: figures.minutesLeftThisHour, used: figures.hourMinutes, most: Usage.mostMinutesAnHour)
                        minutes(T("Today"), left: figures.minutesLeft, used: figures.minutes, most: Usage.mostMinutes)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 12) {
                        requests(T("Recordings today"), left: figures.recordingsLeft, used: figures.recorded, most: figures.mostRecordings)
                        requests(T("AI tidying today"), left: figures.tidyingLeft, used: figures.tidied, most: figures.mostTidying)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    advice
                    HStack(spacing: 12) {
                        Text(T("Groq sets these limits. Recordings and tidying are Groq's own count from your last dictation. Talking time counts Ramble on this Mac only, and very short clips count as 10 seconds.")).note()
                        Spacer(minLength: 0)
                        TextButton(text: T("Groq's full limits")) { openURL(URL(string: "https://console.groq.com/docs/rate-limits")!) }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private func minutes(_ name: String, left: Double, used: Double, most: Int) -> some View {
        limit(name, left: Usage.minutes(left), used: used / Double(most), note: T("{0} of {1} min used", Int(used.rounded(.up)), most))
    }

    private func requests(_ name: String, left: Int, used: Int, most: Int) -> some View {
        limit(name, left: "\(left)", used: Double(used) / Double(max(1, most)), note: T("{0} of {1} used", used, most))
    }

    private func limit(_ name: String, left: String, used: Double, note: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(name).note().padding(.bottom, 4)
            Text(T("{0} left", left)).stat(22)
            Progress(name: name, value: used).padding(.top, 12).padding(.bottom, 8)
            Text(note).note()
        }
        .padding(EdgeInsets(top: 16, leading: 20, bottom: 18, trailing: 20))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card()
    }

    private var advice: some View {
        VStack(alignment: .leading, spacing: 16) {
            tip("Say it in one go", "A 5 second recording and a 5 minute one each use 1 of your 200. Aim for a minute or so and you can use all 4 hours.")
            tip("Talk for as long as you need", "Every 10 minutes Ramble counts down, saves at your next pause and keeps listening. Each part uses 1 of your 200.")
            tip("Running low? Take a short break", "Your allowance comes back bit by bit all day, so there is no need to wait until midnight.")
            tip("Tidying runs out? You still get your words", "Ramble mode and Translate use it, Word for word does not. Without it Ramble only takes out the ums and simple corrections, and cannot translate.")
            tip("Run out? Your last recording is kept", "Ramble tells you how long to wait. After that, click its icon in the menu bar to get the text.")
        }
        .padding(EdgeInsets(top: 18, leading: 20, bottom: 20, trailing: 20))
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }

    private func tip(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(T(title)).fontWeight(.semibold)
            Text(T(detail)).note()
        }
    }
}
