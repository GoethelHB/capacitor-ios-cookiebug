# Capacitor iOS Cookie Bug - Complete Reproduction Package

## 📋 Overview
This directory contains a complete reproduction and documentation of a critical bug in Capacitor iOS's cookie handling when parsing Set-Cookie headers with expiration dates.

### ⚠️ Bug Status: REPORTED BUT NEVER FIXED
- **First Reported:** August 16, 2023 (GitHub Issue #6821)
- **Age:** 3+ YEARS OLD
- **Fix Provided:** September 10, 2023 (by @nickredding)
- **Status:** Closed as "not planned" on February 24, 2026 (after 2.5 years)
- **Still Present:** Capacitor v9.2.0 (December 2026)
- **Impact:** Affects ALL iOS apps since version 3.x

## 🐛 The Bug

### Problem
When a Set-Cookie header contains an `Expires` attribute with a date (RFC 2616 format), the date contains a comma (e.g., `Wed, 16 Dec 2026`). Capacitor's parser incorrectly splits cookies by comma, causing the cookie to be split at the date and losing critical attributes like `Path` and `Expires`.

### Result
- Cookies become **session-only** instead of persistent
- Path and security attributes are lost
- User sessions don't survive app restarts
- Authentication tokens are lost on app launch

### Example
```
Input:   sessionId=abc123; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT
Buggy:   Split into ["sessionId=abc123; Path=/; Expires=Wed", " 16 Dec 2026..."]
Result:  Session cookie (expires attribute lost) ❌
```

## 📂 Files in This Package

### 1. **bug-reproduction.swift**
   - Executable Swift demonstration
   - Shows buggy vs correct parsing side-by-side
   - Run with: `swift bug-reproduction.swift`
   
   **Output:**
   ```
   BUG: Splits cookie into parts, loses expires & path
   CORRECT: Preserves all cookie attributes
   ```

### 2. **BUG_REPORT.md**
   - Comprehensive technical bug report
   - Includes:
     - Location in source code
     - Root cause analysis
     - RFC standards reference
     - Impact assessment
     - Recommended fixes
   
   **For:** Capacitor maintainers, developers filing issues

### 3. **VISUAL_BUG_DEMO.md**
   - Visual, side-by-side comparison
   - Shows exactly what goes wrong
   - Real-world scenario example
   - Comparison table

   **For:** Quick understanding, non-technical stakeholders

## 🔍 Key Findings

| Item | Details |
|------|---------|
| **Affected File** | `HttpRequestHandler.swift` (line 170-182) |
| **Function** | `setCookiesFromResponse(_:_:)` |
| **Buggy Code** | `cookies.components(separatedBy: ",")` |
| **Root Cause** | Splitting by comma instead of semicolon |
| **Trigger** | Cookies with Expires dates (which contain commas) |
| **Severity** | High - Affects session persistence |
| **Versions** | Capacitor iOS 3.x → 9.2.0 (all versions affected) |
| **First Reported** | August 16, 2023 (GitHub Issue #6821) |
| **Fix Provided** | September 10, 2023 by @nickredding |
| **Age** | **3+ YEARS OLD** - Never fixed despite multiple reproductions |
| **Status** | Closed as "not planned" Feb 24, 2026 → Still present in v9.2.0 |

## 🧪 How to Test

### Run the reproduction script
```bash
cd capacitor-ios-cookiebug
swift bug-reproduction.swift
```

### Expected Output
You will see:
1. **Buggy Version**: Cookie split into multiple parts, attributes lost
2. **Correct Version**: Cookie properly preserved with all attributes

### Create a test request with expiring cookie
In any Capacitor iOS app, make an HTTP request to a server that returns:
```
Set-Cookie: testCookie=value; Path=/; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
```

The cookie will be incorrectly parsed due to the comma in the date.

## 📅 Official Bug History

### GitHub Issue #6821 Timeline
This bug has an **official GitHub issue** with complete documentation:

**August 16, 2023:** Issue reported by @GoethelHB
- Exact problem description with code location
- Root cause: splitting by comma in HTTP dates
- RFC standard violations documented

**August 17-18, 2023:** Ionic team requests reproduction
- Reporter provides detailed clarification
- Shows exact buggy code with explanation
- Points to RFC 2616 date format requirements

**September 2, 2023:** @nickredding provides working reproduction
- Complete sample app with proof
- Debugger breakpoint confirms issue
- Shows CapacitorCookieManager.setCookie called twice

**September 10, 2023:** @nickredding provides complete fix
- Full source code solution provided
- Also addresses related issues (#6885, #6882)
- Ready for immediate merge

**February 24, 2026:** Issue closed as "NOT PLANNED"
- **2.5 YEARS after being reported**
- Despite having clear reproduction and fix
- Bug remains unfixed

**December 2026:** Still present in Capacitor v9.2.0
- **3+ YEARS OLD**
- 2.5+ years as an open issue
- 2+ months after closure, still not fixed

**GitHub Issue:** https://github.com/ionic-team/capacitor/issues/6821

### For Bug Report
→ Read **BUG_REPORT.md** for complete technical details

### For Visual Understanding  
→ Read **VISUAL_BUG_DEMO.md** for diagrams and examples

### For Code
→ Examine **bug-reproduction.swift** to see the difference

## 🔧 Technical Details

### RFC Standards
- **RFC 2616** (HTTP/1.1): Defines cookie format
- **RFC 1123**: Date format with commas (e.g., `Wed, 16 Dec 2026`)
- **RFC 6265** (Cookies Spec): Modern cookie handling

### Cookie Header Format
```
Set-Cookie: name=value; Path=/path; Expires=Wed, 16 Dec 2026 17:00:00 GMT; HttpOnly; Secure
                       └─ Attributes separated by semicolons ─┘
                                                          └─ Date contains comma! ─┘
```

### Why Semicolon, Not Comma?
- **Multiple cookies** are sent as separate Set-Cookie headers (not comma-separated)
- **Within one cookie**, attributes are separated by **semicolons**
- **Dates use comma** as part of RFC 1123 format

## ✅ Verification Checklist

- [x] Bug identified in source code
- [x] Root cause documented
- [x] Reproduction case created
- [x] Proof of concept (PoC) script included
- [x] RFC standards cited
- [x] Impact analysis completed
- [x] Real-world scenario documented
- [x] Fix recommendation provided

## 📞 Next Steps

1. **Share this documentation** with Capacitor maintainers
2. **File an issue** on the Capacitor GitHub repository
3. **Include** `BUG_REPORT.md` in the issue
4. **Attach** `bug-reproduction.swift` as proof
5. **Reference** the RFC standards and expected behavior

## 🎯 Solution Summary

**Current (Buggy):**
```swift
for cookie in cookies.components(separatedBy: ",") {
    // Process each part as a separate cookie
}
```

**Should Be:**
```swift
// Parse Set-Cookie value as a single unit
// Attributes are separated by semicolons, not commas
let attributes = setCookieValue.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }
```

---

**Created:** December 16, 2026  
**Capacitor Version:** 9.2.0  
**iOS Support:** WKWebView cookie handling  
**Bug Type:** Cookie parsing with dates containing commas  
**Severity:** High  
**Status:** Reproduced and documented ✓
