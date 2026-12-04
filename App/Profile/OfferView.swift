import SwiftUI

/// The trial offer. Fair by design: exact dates and amount, cancel in one tap. Demo only, no StoreKit.
struct OfferView: View {
    @Environment(AppState.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var yearly = true
    @State private var drawn: CGFloat = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Spacer()
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .light)).foregroundStyle(Brand.ink)
                        .frame(width: 44, height: 44)
                }
            }
            MarkedText(before: "", marked: "Keep", after: "what you learn.", size: 44, weight: .medium, animate: true)

            // Timeline
            ZStack(alignment: .topLeading) {
                Rectangle().fill(Brand.ink).frame(width: 1.5)
                    .scaleEffect(y: drawn, anchor: .top)
                    .padding(.leading, 7).padding(.vertical, 10)
                VStack(alignment: .leading, spacing: 26) {
                    point("Today", "Full access starts", filled: true)
                    point(Dates.remind, "We remind you by email and push")
                    point(Dates.chargeShort, "$59.99, unless you cancel", marked: true)
                }
            }
            .padding(.top, 30)
            .overlay(alignment: .bottomTrailing) {
                VStack(spacing: -4) {
                    PenNote(text: "no surprises", size: 21)
                    MarkView(pose: .calendar, size: 84).scaleEffect(x: -1)
                }
                .offset(x: 6, y: 34)
            }

            Spacer()

            VStack(spacing: 10) {
                plan(title: "Yearly · $59.99", sub: "about $5 a month · 7 days free", on: yearly) { yearly = true }
                plan(title: "Monthly · $9.99", sub: "no trial", on: !yearly) { yearly = false }
            }
            .sensoryFeedback(.selection, trigger: yearly)

            Button(yearly ? "Start free trial" : "Subscribe") {
                app.subscribed = true
                dismiss()
            }
            .buttonStyle(InkButtonStyle())
            .padding(.top, 18)
            Text("Cancel in one tap. We'll remind you 2 days before.")
                .font(Fonts.serif(15))
                .foregroundStyle(Brand.secondary)
                .frame(maxWidth: .infinity)
                .padding(.top, 12)
            HStack(spacing: 18) {
                Button("Restore") {}
                Button("Pay on the web") {}
                Button("Terms") {}
            }
            .font(Fonts.label(12, .medium))
            .foregroundStyle(Brand.secondary)
            .frame(maxWidth: .infinity)
            .padding(.top, 14)
        }
        .padding(.horizontal, Metrics.margin)
        .padding(.bottom, 8)
        .paperBackground()
        .onAppear { withAnimation(.easeOut(duration: 0.9).delay(0.3)) { drawn = 1 } }
    }

    private func point(_ when: String, _ what: String, filled: Bool = false, marked: Bool = false) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Circle()
                .fill(filled ? Brand.ink : Brand.paper)
                .overlay(Circle().stroke(Brand.ink, lineWidth: 1.5))
                .frame(width: 15, height: 15)
                .padding(.top, 5)
            VStack(alignment: .leading, spacing: 3) {
                Text(when).font(Fonts.serif(21, .medium)).foregroundStyle(Brand.ink)
                    .padding(.horizontal, marked ? 3 : 0)
                    .highlighted(marked)
                Text(what).font(Fonts.serif(17)).foregroundStyle(Brand.secondary)
            }
        }
    }

    private func plan(title: String, sub: String, on: Bool, tap: @escaping () -> Void) -> some View {
        Button { withAnimation(.spring(duration: 0.25)) { tap() } } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(Fonts.serif(20, .medium))
                    Text(sub).font(Fonts.serif(15)).foregroundStyle(Brand.secondary)
                }
                Spacer()
                Image(systemName: on ? "checkmark.circle.fill" : "circle").font(.system(size: 24, weight: .light))
            }
            .foregroundStyle(Brand.ink)
            .padding(16)
            .background(Brand.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).stroke(on ? Brand.ink : Brand.rule, lineWidth: on ? 1.5 : 1))
        }
        .buttonStyle(.plain)
    }
}
