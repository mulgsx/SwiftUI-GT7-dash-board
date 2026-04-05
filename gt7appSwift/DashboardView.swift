import SwiftUI

struct DashboardView: View {
    @Environment(GT7Service.self) private var service

    var body: some View {
        NavigationView {
            VStack {
                // RPM display card
                VStack(alignment: .leading) {
                    Text("\(Int(service.packet?.rpm ?? 0)) RPM")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(.black)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
                .padding(.horizontal)

                Spacer()
            }
            .navigationTitle("GT7 RPM Tracker")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(action: { showMenu = true }) {
                        Image(systemName: "line.3.horizontal")
                            .foregroundColor(.primary)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $showMenu) {
            SettingsView()
        }
    }

    @State private var showMenu = false
}

#Preview {
    DashboardView()
        .environment(GT7Service())
}
