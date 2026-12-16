# Cookie Parsing Bug - Visual Demonstration

## Test Case: Cookie with Expires Date

### Input Set-Cookie Header
```
sessionId=abc123def456; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
```

### Note the Date Format
The `Expires` attribute contains the date: `Wed, 16 Dec 2026 17:00:00 GMT`
This is RFC 2616 format which includes a comma after the weekday.

---

## ❌ BUGGY BEHAVIOR (Current Implementation)

### Code
```swift
for cookie in cookies.components(separatedBy: ",") {
```

### What Happens
The string is split by **every comma**:

```
Input string broken at commas (↓):

sessionId=abc123def456; Path=/; Expires=Wed
                                        ↑ SPLIT HERE!

, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
↑ AND HERE!
```

### Result
Two "cookies" are created:

**Part 1:**
```
sessionId=abc123def456; Path=/; Expires=Wed
```
- Cookie name: `sessionId`
- Cookie value: `abc123def456`
- Path: `/` ✓
- Expires: `Wed` (INCOMPLETE! ❌)
- HttpOnly: ✗ LOST
- Secure: ✗ LOST

**Part 2:**
```
 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
```
- Not recognized as a cookie at all
- Treated as garbage/malformed
- Attributes lost

### Impact
```
Result: Cookie becomes SESSION-ONLY
        (no expiration, loses path and security attributes)
```

---

## ✓ CORRECT BEHAVIOR (Expected)

### Code
```swift
// Parse Set-Cookie header as a single value
// Attributes are separated by semicolons, not commas
let cookieAttributes = setCookieValue.split(separator: ";")
```

### What Happens
The string is NOT split by commas. The entire header is treated as one cookie:

```
Input string structure:

[Cookie Definition] ; [Attribute] ; [Attribute] ; [Attribute]
sessionId=abc123...  ; Path=/    ; Expires=... ; HttpOnly    ; Secure

NO COMMAS WITHIN COOKIE - safe to parse!
```

### Result
One cookie is correctly parsed:

```
Cookie: sessionId
Value: abc123def456
Path: / ✓
Expires: Wed, 16 Dec 2026 17:00:00 GMT ✓
HttpOnly: true ✓
Secure: true ✓
```

### Impact
```
Result: Persistent cookie with full attributes preserved
        (expires at correct time, path respected, security flags set)
```

---

## Comparison Table

| Aspect | Buggy | Correct |
|--------|-------|---------|
| **Parsing Method** | Split by comma | Parse as single value |
| **Cookies Created** | 2 fragments | 1 complete cookie |
| **Path Preserved** | ✗ Partial (Part 1 only) | ✓ Yes |
| **Expires Preserved** | ✗ Incomplete | ✓ Yes |
| **HttpOnly Preserved** | ✗ Lost | ✓ Yes |
| **Secure Preserved** | ✗ Lost | ✓ Yes |
| **Cookie Lifetime** | Session only ❌ | Persistent ✓ |
| **User Impact** | Lost session on app restart | Session persists correctly |

---

## Real-World Scenario

### Server sends:
```
HTTP/1.1 200 OK
Set-Cookie: authToken=xyz789abc; Path=/api; Expires=Thu, 17 Dec 2026 10:30:00 GMT; HttpOnly; Secure
```

### Capacitor iOS (buggy):
1. Receives header value
2. Splits by comma: `["authToken=xyz789abc; Path=/api; Expires=Thu", " 17 Dec 2026 10:30:00 GMT; HttpOnly; Secure"]`
3. Tries to parse both as separate cookies
4. Result: Malformed cookie, becomes session-only
5. User logs out when app is closed ❌

### Capacitor iOS (fixed):
1. Receives header value
2. Parses as single cookie with attributes
3. Correctly extracts: name, value, path, expiration, flags
4. Result: Cookie properly stored
5. User remains logged in after app restart ✓

---

## Fix Summary

**Problem:** Cookies split by comma, breaking when date contains commas

**Solution:** Parse Set-Cookie headers as single values, using semicolon-based attribute parsing (not comma-based cookie splitting)

**RFC Reference:** [RFC 2616 - Set-Cookie](https://tools.ietf.org/html/rfc2616#section-4.2)
