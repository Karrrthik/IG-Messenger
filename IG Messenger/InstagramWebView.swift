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
                
                /* Explore page customization */
                body[data-explore-blocked] article,
                body[data-explore-blocked] main > div > div > div:not(:first-child) {
                    display: none !important;
                }
                
                #explore-blocked-message {
                    display: flex;
                    justify-content: center;
                    align-items: center;
                    height: 60vh;
                    font-size: 32px;
                    font-weight: bold;
                    color: #262626;
                    text-align: center;
                }
            `;
            document.head.appendChild(style);
        })();
        """
        
        // Block explore page content
        let blockExploreContent = """
        (function() {
            var hiddenElements = [];
            
            function hideExplorePosts() {
                if (window.location.pathname === '/explore/' || window.location.pathname === '/explore') {
                    document.body.setAttribute('data-explore-blocked', 'true');
                    
                    // Target only explore grid items specifically
                    document.querySelectorAll('main article').forEach(function(el) {
                        if (!el.hasAttribute('data-hidden-by-script')) {
                            el.setAttribute('data-hidden-by-script', 'true');
                            el.style.display = 'none';
                            hiddenElements.push(el);
                        }
                    });
                    
                    // Hide post thumbnail links in explore
                    document.querySelectorAll('main a[href^="/p/"], main a[href^="/reel/"]').forEach(function(link) {
                        if (window.location.pathname.startsWith('/explore')) {
                            var parent = link.closest('div');
                            if (parent && !parent.hasAttribute('data-hidden-by-script')) {
                                parent.setAttribute('data-hidden-by-script', 'true');
                                parent.style.display = 'none';
                                hiddenElements.push(parent);
                            }
                        }
                    });
                    
                    // Add message if not already present
                    if (!document.getElementById('explore-blocked-message')) {
                        var message = document.createElement('div');
                        message.id = 'explore-blocked-message';
                        message.textContent = 'ONLY FOR SEARCH';
                        
                        var main = document.querySelector('main');
                        if (main) {
                            main.appendChild(message);
                        }
                    }
                } else {
                    // Restore hidden elements when leaving explore
                    document.body.removeAttribute('data-explore-blocked');
                    
                    hiddenElements.forEach(function(el) {
                        el.removeAttribute('data-hidden-by-script');
                        el.style.display = '';
                    });
                    hiddenElements = [];
                    
                    var message = document.getElementById('explore-blocked-message');
                    if (message) {
                        message.remove();
                    }
                }
            }
            
            // Run on load
            hideExplorePosts();
            setTimeout(hideExplorePosts, 500);
            setTimeout(hideExplorePosts, 1000);
            setTimeout(hideExplorePosts, 2000);
            setTimeout(hideExplorePosts, 3000);
            
            // Watch for DOM changes but only hide if on explore page
            var observer = new MutationObserver(function(mutations) {
                if (window.location.pathname === '/explore/' || window.location.pathname === '/explore') {
                    hideExplorePosts();
                }
            });
            
            observer.observe(document.body, {
                childList: true,
                subtree: true
            });
        })();
        """
        
        let combinedScript = preventFullscreen + "\n" + hideReelsCSS + "\n" + blockExploreContent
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
                    
                    body[data-explore-blocked] article,
                    body[data-explore-blocked] main > div > div > div:not(:first-child) {
                        display: none !important;
                    }
                    
                    #explore-blocked-message {
                        display: flex;
                        justify-content: center;
                        align-items: center;
                        height: 60vh;
                        font-size: 32px;
                        font-weight: bold;
                        color: #262626;
                        text-align: center;
                    }
                `;
                document.head.appendChild(style);
            })();
            """
            
            let blockExploreContent = """
            (function() {
                var hiddenElements = [];
                
                function hideExplorePosts() {
                    if (window.location.pathname === '/explore/' || window.location.pathname === '/explore') {
                        document.body.setAttribute('data-explore-blocked', 'true');
                        
                        document.querySelectorAll('main article').forEach(function(el) {
                            if (!el.hasAttribute('data-hidden-by-script')) {
                                el.setAttribute('data-hidden-by-script', 'true');
                                el.style.display = 'none';
                                hiddenElements.push(el);
                            }
                        });
                        
                        document.querySelectorAll('main a[href^="/p/"], main a[href^="/reel/"]').forEach(function(link) {
                            if (window.location.pathname.startsWith('/explore')) {
                                var parent = link.closest('div');
                                if (parent && !parent.hasAttribute('data-hidden-by-script')) {
                                    parent.setAttribute('data-hidden-by-script', 'true');
                                    parent.style.display = 'none';
                                    hiddenElements.push(parent);
                                }
                            }
                        });
                        
                        if (!document.getElementById('explore-blocked-message')) {
                            var message = document.createElement('div');
                            message.id = 'explore-blocked-message';
                            message.textContent = 'ONLY FOR SEARCH';
                            
                            var main = document.querySelector('main');
                            if (main) {
                                main.appendChild(message);
                            }
                        }
                    } else {
                        document.body.removeAttribute('data-explore-blocked');
                        
                        hiddenElements.forEach(function(el) {
                            el.removeAttribute('data-hidden-by-script');
                            el.style.display = '';
                        });
                        hiddenElements = [];
                        
                        var message = document.getElementById('explore-blocked-message');
                        if (message) {
                            message.remove();
                        }
                    }
                }
                
                hideExplorePosts();
                setTimeout(hideExplorePosts, 500);
                setTimeout(hideExplorePosts, 1000);
                setTimeout(hideExplorePosts, 2000);
                setTimeout(hideExplorePosts, 3000);
                
                var observer = new MutationObserver(function(mutations) {
                    if (window.location.pathname === '/explore/' || window.location.pathname === '/explore') {
                        hideExplorePosts();
                    }
                });
                
                observer.observe(document.body, {
                    childList: true,
                    subtree: true
                });
                
                var lastPath = window.location.pathname;
                setInterval(function() {
                    if (window.location.pathname !== lastPath) {
                        lastPath = window.location.pathname;
                        hideExplorePosts();
                    }
                }, 100);
            })();
            """
            
            webView.evaluateJavaScript(preventFullscreen + "\n" + hideReelsCSS + "\n" + blockExploreContent, completionHandler: nil)
        }
    }
}
