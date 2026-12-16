# Bug Report: Cookie Parsing Error in Capacitor iOS

## Summary
The `setCookiesFromResponse` function in Capacitor's `HttpRequestHandler.swift` incorrectly parses Set-Cookie headers when the cookie contains an `Expires` attribute with a date. The date format (RFC 2616) includes commas, which causes the cookie string to be split incorrectly.

## Location
**File:** `/node_modules/@capacitor/ios/Sources/Capacitor/Plugins/HttpRequestHandler.swift`
**Function:** `setCookiesFromResponse(_:_:)` (lines 170-182)
**Problematic Code:**
```swift
public static func setCookiesFromResponse(_ response: HTTPURLResponse, _ config: InstanceConfiguration?) {
    let headers = response.allHeaderFields
    if let cookies = headers["Set-Cookie"] as? String {
        for cookie in cookies.components(separatedBy: ",") {  // ❌ BUGGY LINE
            let domainComponents = cookie.lowercased().components(separatedBy: "domain=")
            if domainComponents.count > 1 {
                CapacitorCookieManager(config).setCookie(
                    domainComponents[1].components(separatedBy: ";")[0],
                    cookie
                )
            } else {
                CapacitorCookieManager(config).setCookie("", cookie)
            }
        }
    }
    CapacitorCookieManager(config).syncCookiesToWebView()
}
```

## Root Cause
The function splits cookies by comma using `components(separatedBy: ",")`. However, HTTP date formats follow RFC 2616 and include commas:
```
Wed, 16 Dec 2026 17:00:00 GMT
```

When a Set-Cookie header contains an `Expires` attribute with such a date, the comma in the date causes incorrect splitting.

## Example

### Input (Set-Cookie header):
```
sessionId=abc123def456; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
```

### Buggy Behavior (current):
The string is split by comma into:
```
Part 0: "sessionId=abc123def456; Path=/; Expires=Wed"
Part 1: " 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure"
```

### Results:
- **Part 0:** Contains the cookie name, value, path, but incomplete expires value
- **Part 1:** Treated as a separate cookie, losing path and expires attributes
- **Consequence:** The cookie becomes a **session cookie** instead of persisting

### Expected Behavior:
The entire header value should be treated as one cookie with these attributes:
```
sessionId=abc123def456; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
```

## Why This Matters
1. **Session vs Persistent Cookies:** Cookies lose their `Expires` attribute, making them session-only
2. **Path Information:** The `Path` attribute may be lost or corrupted
3. **Security Attributes:** `HttpOnly` and `Secure` flags may be separated from the cookie
4. **User Impact:** User sessions don't persist across app restarts

## RFC Standards
According to [RFC 2616 (HTTP/1.1)](https://tools.ietf.org/html/rfc2616#section-14.37):
- Cookies are defined as a single value in the Set-Cookie header
- Cookie attributes are separated by **semicolons** (`;`)
- Dates are formatted with commas as part of the RFC 1123 date format

## Solution
Instead of splitting by comma, the parsing should:
1. Treat each Set-Cookie header as a single cookie (Apple's URLResponse typically handles multiple headers separately)
2. Split attributes by semicolons only
3. If multiple cookies need to be parsed, use a more sophisticated parsing algorithm that:
   - Recognizes date formats
   - Respects attribute boundaries
   - Properly handles the relationship between attribute names and values

## Proof of Concept
See `bug-reproduction.swift` in this directory for a Swift implementation demonstrating:
- The buggy behavior (splitting by comma)
- The expected behavior (preserving cookie structure)
- The impact on cookie attributes

### Run the PoC:
```bash
swift bug-reproduction.swift
```

### Output:
```
=== BUGGY VERSION ===
Original Set-Cookie header:
sessionId=abc123def456; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure

Splitting by comma (BUGGY APPROACH):

Cookie part 0: sessionId=abc123def456; Path=/; Expires=Wed
✓ Contains 'path'
✓ Contains 'expires'

Cookie part 1:  16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
✗ LOST 'path' attribute - will default to current path
✗ LOST 'expires' attribute - will become session cookie!
```

## Affected Versions
- Capacitor iOS 9.x (and likely earlier versions)

## Impact
- **High:** Affects all Capacitor iOS apps that receive cookies with expiration dates
- **Breaking:** Existing apps may have worked around this issue
- **Security:** Session management may be compromised

## Recommended Fix
Replace the comma-separated splitting with proper Set-Cookie header parsing that respects RFC standards.
