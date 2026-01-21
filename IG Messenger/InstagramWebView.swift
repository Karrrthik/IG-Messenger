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
        let configuration = WKWebViewConfiguration()
        configuration.allowsInlineMediaPlayback = true
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.allowsPictureInPictureMediaPlayback = false
        
        // Inject JavaScript to prevent fullscreen video
        let preventFullscreen = """
        (function() {
            // Override fullscreen API
            document.addEventListener('webkitfullscreenchange', function(e) {
                if (document.webkitFullscreenElement) {
                    document.webkitExitFullscreen();
                }
            }, true);
            
            // Prevent fullscreen on videos
            document.addEventListener('click', function(e) {
                var video = e.target.closest('video');
                if (video) {
                    video.removeAttribute('controls');
                    video.setAttribute('playsinline', 'true');
                    video.setAttribute('webkit-playsinline', 'true');
                    video.webkitEnterFullscreen = function() {};
                    video.webkitEnterFullScreen = function() {};
                }
            }, true);
            
            // Monitor for new video elements
            var observer = new MutationObserver(function(mutations) {
                document.querySelectorAll('video').forEach(function(video) {
                    video.setAttribute('playsinline', 'true');
                    video.setAttribute('webkit-playsinline', 'true');
                    video.removeAttribute('controls');
                    video.webkitEnterFullscreen = function() {};
                    video.webkitEnterFullScreen = function() {};
                });
            });
            
            observer.observe(document.body, {
                childList: true,
                subtree: true
            });
        })();
        """
        
        // Inject CSS to hide the Reels button
        let hideReelsCSS = """
        (function() {
            var style = document.createElement('style');
            style.innerHTML = `
                /* Hide Reels button in nav bar */
                a[href*="/reels/"],
                a[href="/reels/"],
                a[href="/clips/"],
                svg[aria-label*="Reels"],
                svg[aria-label*="reels"] {
                    display: none !important;
                }
                
                /* Hide any nav item containing reels */
                nav a[href*="reels"] {
                    display: none !important;
                }
            `;
            document.head.appendChild(style);
        })();
        """
        
        let combinedScript = preventFullscreen + "\n" + hideReelsCSS
        let userScript = WKUserScript(source: combinedScript, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        configuration.userContentController.addUserScript(userScript)
        
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        
        // Load Instagram Direct inbox
        if let url = URL(string: "https://www.instagram.com/direct/") {
            let request = URLRequest(url: url)
            webView.load(request)
        }
        
        context.coordinator.webView = webView
        return webView
    }
    
    func updateUIView(_ webView: WKWebView, context: Context) {
        // No updates needed
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator()
    }
    
    class Coordinator: NSObject, WKNavigationDelegate {
        weak var webView: WKWebView?
        
        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            
            guard let url = navigationAction.request.url else {
                decisionHandler(.cancel)
                return
            }
            
            // Just log and allow all navigation
            print("📍 Navigating to: \(url.absoluteString)")
            decisionHandler(.allow)
        }
        
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Re-inject scripts after each page load to ensure they persist
            let preventFullscreen = """
            (function() {
                document.querySelectorAll('video').forEach(function(video) {
                    video.setAttribute('playsinline', 'true');
                    video.setAttribute('webkit-playsinline', 'true');
                    video.removeAttribute('controls');
                    video.webkitEnterFullscreen = function() {};
                    video.webkitEnterFullScreen = function() {};
                });
                
                var observer = new MutationObserver(function(mutations) {
                    document.querySelectorAll('video').forEach(function(video) {
                        video.setAttribute('playsinline', 'true');
                        video.setAttribute('webkit-playsinline', 'true');
                        video.removeAttribute('controls');
                        video.webkitEnterFullscreen = function() {};
                        video.webkitEnterFullScreen = function() {};
                    });
                });
                
                observer.observe(document.body, {
                    childList: true,
                    subtree: true
                });
            })();
            """
            
            let hideReelsCSS = """
            (function() {
                var style = document.createElement('style');
                style.innerHTML = `
                    a[href*="/reels/"],
                    a[href="/reels/"],
                    a[href="/clips/"],
                    svg[aria-label*="Reels"],
                    svg[aria-label*="reels"] {
                        display: none !important;
                    }
                    nav a[href*="reels"] {
                        display: none !important;
                    }
                `;
                document.head.appendChild(style);
            })();
            """
            
            webView.evaluateJavaScript(preventFullscreen + "\n" + hideReelsCSS, completionHandler: nil)
        }
    }
}
