/// Bug Reproduction Test: Cookie parsing with Expire-Date containing commas
/// 
/// This demonstrates the bug in Capacitor's setCookiesFromResponse function
/// where cookies with dates (which contain commas) are incorrectly split.

import Foundation

// Simulating the buggy function from HttpRequestHandler.swift
func buggySetCookiesFromResponse(setCookieHeader: String) {
    print("=== BUGGY VERSION ===")
    print("Original Set-Cookie header:")
    print(setCookieHeader)
    print("\nSplitting by comma (BUGGY APPROACH):")
    
    for (index, cookie) in setCookieHeader.components(separatedBy: ",").enumerated() {
        print("\nCookie part \(index): \(cookie)")
        if cookie.lowercased().contains("path=") {
            print("✓ Contains 'path'")
        } else {
            print("✗ LOST 'path' attribute - will default to current path")
        }
        
        if cookie.lowercased().contains("expires=") {
            print("✓ Contains 'expires'")
        } else {
            print("✗ LOST 'expires' attribute - will become session cookie!")
        }
    }
}

// Correct parsing approach
func correctSetCookiesFromResponse(setCookieHeader: String) {
    print("\n\n=== CORRECT VERSION ===")
    print("Original Set-Cookie header:")
    print(setCookieHeader)
    print("\nProper cookie parsing (by semicolon separator):")
    
    // Split by comma to separate multiple cookies
    // But first, we need to identify where cookies actually end
    // A cookie ends when we see a cookie attribute date format like:
    // "Wed, 16 Dec 2026" or by parsing more carefully
    
    // Better approach: Split by semicolon within each cookie, 
    // and use a regex or more intelligent parsing
    let cookies = splitCookiesProperly(setCookieHeader)
    
    for (index, cookie) in cookies.enumerated() {
        print("\nCookie \(index): \(cookie)")
        if cookie.lowercased().contains("path=") {
            print("✓ Contains 'path' - PRESERVED")
        }
        
        if cookie.lowercased().contains("expires=") {
            print("✓ Contains 'expires' - PRESERVED")
        }
    }
}

// Helper function that properly splits cookies
// Handles the fact that Set-Cookie headers can have multiple cookies separated by commas,
// but dates within cookies also contain commas
func splitCookiesProperly(_ headerValue: String) -> [String] {
    // The Set-Cookie header format is tricky because:
    // 1. Multiple Set-Cookie headers can exist (they appear as separate headers, not comma-separated)
    // 2. Within a single Set-Cookie header, there's ONE cookie with attributes
    // 3. Attributes are separated by semicolons
    // 4. But dates contain commas (e.g., "Wed, 16 Dec 2026 17:00:00 GMT")
    
    // For a single Set-Cookie header value, we should NOT split by comma at all
    // The comma in the date is part of the expires attribute value
    
    // However, if somehow multiple Set-Cookie headers are concatenated with commas,
    // we need smarter parsing:
    
    var cookies: [String] = []
    var currentCookie = ""
    var inDateValue = false
    
    for char in headerValue {
        if char == ";" {
            currentCookie.append(char)
            // Check if next attribute is "expires="
        } else if char == "," && !inDateValue {
            // This comma separates cookies (not part of a date)
            if !currentCookie.trimmingCharacters(in: .whitespaces).isEmpty {
                cookies.append(currentCookie)
                currentCookie = ""
            }
        } else {
            currentCookie.append(char)
            
            // Simple heuristic: if we're in an "expires=" value, dates may have commas
            if currentCookie.lowercased().contains("expires=") {
                inDateValue = true
            }
            // Reset when we hit a semicolon (end of attribute)
            if char == ";" {
                inDateValue = false
            }
        }
    }
    
    if !currentCookie.trimmingCharacters(in: .whitespaces).isEmpty {
        cookies.append(currentCookie)
    }
    
    return cookies
}

// Test case with realistic Set-Cookie header
let testSetCookieHeader = "sessionId=abc123def456; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure"

print("BUG REPRODUCTION: Cookie with Expires date containing commas\n")
print(String(repeating: "=", count: 70))

buggySetCookiesFromResponse(setCookieHeader: testSetCookieHeader)
correctSetCookiesFromResponse(setCookieHeader: testSetCookieHeader)

print("\n" + String(repeating: "=", count: 70))
print("\nEXPECTED vs ACTUAL:")
print("Expected: 1 cookie with all attributes (path, expires, httponly, secure)")
print("Actual (buggy): Split into multiple parts, losing path and expires!")
