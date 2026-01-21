//
//  InstagramWebView.swift
//  IG Messenger
//
//  Created by Karthik Nambiar on 2026-01-21.
//

import SwiftUI
import WebKit

struct InstagramWebView: UIViewRepresentable {
    
    func makeUIView(context: Context) -> WKWebView {
        let webView = WKWebView()
        
        // Load Instagram
        if let url = URL(string: "https://www.instagram.com") {
            let request = URLRequest(url: url)
            webView.load(request)
        }
        
        return webView
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
        // No updates needed
    }
}
