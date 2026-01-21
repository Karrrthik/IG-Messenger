//
//  ContentView.swift
//  IG Messenger
//
//  Created by Karthik Nambiar on 2026-01-21.
//

import SwiftUI

struct ContentView: View {
    var body: some View {
        InstagramWebView()
            .ignoresSafeArea(edges: .bottom)
    }
}

#Preview {
    ContentView()
}
