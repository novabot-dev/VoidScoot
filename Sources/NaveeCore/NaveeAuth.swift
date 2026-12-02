import Foundation

/// DTBleSDK auth/checksum helpers reversed from DTBleSDK.framework.
/// CONFIRMED by decomp/disasm:
/// - getCheckString @ 0x5330
/// - validateHex @ 0x63d0 + block 0x64a8
/// - getHexByDecimal @ 0x6898
/// - checkResultWithData @ 0x4338
/// - cmdString:data: @ 0x50f4
public enum NaveeAuth {
    static let arr1: [String] = ["09", "4c", "d7", "6e", "2e", "6d", "28", "5f", "03", "c6", "d1", "59", "ab", "e3", "d5", "97", "99", "37", "3d", "3d", "37", "63", "e7", "80", "69", "53", "e4", "c9", "1c", "60", "89", "5c", "e8", "19", "ce", "51", "8d", "9b", "db", "ae", "a4", "3c", "f7", "f1", "7c", "ee", "e0", "ae", "7b", "cb", "07", "b2", "b6", "44", "9f", "d4", "bf", "c7", "af", "9d", "cb", "00", "bf", "09", "56", "83", "9f", "fc", "82", "5e", "22", "52", "32", "f3", "42", "37", "be", "8e", "5d", "06", "c6", "56", "ac", "fc", "3a", "95", "08", "f1", "51", "dc", "69", "ba", "67", "2e", "44", "ec", "1b", "2c", "15", "91", "5c", "3f", "f2", "c1", "fd", "eb", "ee", "30", "aa", "94", "7c", "79", "de", "b8", "cb", "63", "6e", "f8", "28", "5e", "f5", "32", "2b", "34", "0f", "e4", "56", "4e", "f3", "f0", "3e", "e1", "68", "53", "26", "2d", "70", "98", "1e", "13", "61", "6f", "5f", "91", "39", "75", "a2", "11", "2c", "34", "96", "fd", "5e", "2f", "76", "e6", "a7", "3c", "f7", "37", "17", "88", "6e", "a5", "9f", "3d", "24", "9b", "e6", "54", "2d", "49", "f1", "00", "0d", "77", "87", "f0", "aa", "e6", "ca", "db", "c1", "cc", "97", "08", "22", "16", "78", "e5", "83", "f8", "0a", "63", "7c", "e6", "9a", "76", "c3", "3d", "c9", "06", "3b", "ae", "98", "b4", "ae", "18", "1e", "eb", "7a", "84", "b1", "30", "73", "d8", "be", "14", "8b", "54", "15", "db", "88", "f5", "a0", "c4", "43", "b6", "c8", "d2", "75", "0c", "eb", "15", "fd", "10", "45", "d1", "fc", "90", "a6", "41", "e0", "a7", "30", "48", "9f", "7c", "01", "54", "03", "9f", "7d", "58", "de", "ac"]
    static let arr2: [String] = ["c8", "ed", "36", "ab", "a6", "36", "8e", "68", "26", "2f", "42", "30", "b0", "79", "56", "bc", "fd", "be", "7e", "2a", "b8", "ea", "cf", "3e", "78", "b4", "22", "4f", "75", "b9", "fd", "31", "0a", "be", "08", "81", "87", "e8", "ec", "2d", "bd", "96", "b1", "b7", "11", "5b", "8a", "c8", "e7", "f3", "53", "cb", "a0", "7b", "f6", "fa", "93", "2e", "41", "f2", "bb", "bf", "b6", "2b", "31", "1b", "5f", "ea", "e3", "b4", "9a", "14", "5c", "b6", "78", "26", "e8", "65", "4c", "d9", "c9", "c6", "9a", "84", "c3", "2d", "d6", "09", "ae", "84", "dd", "4c", "71", "64", "8b", "64", "36", "db", "2c", "8e", "72", "5f", "30", "a0", "ce", "f6", "fd", "23", "e7", "bd", "49", "85", "5b", "08", "12", "cf", "7c", "07", "e1", "13", "b5", "94", "a6", "67", "8c", "f8", "47", "9a", "e7", "ae", "a1", "e4", "3e", "1f", "78", "e7", "1a", "df", "c1", "c8", "73", "91", "48", "fc", "1f", "ba", "d0", "4a", "d3", "e6", "79", "e8", "0b", "4d", "41", "1f", "50", "be", "54", "c0", "5f", "ea", "ec", "e4", "e4", "7a", "72", "ca", "8b", "02", "ac", "6b", "6c", "fb", "c2", "53", "f5", "0b", "1a", "86", "de", "7f", "0c", "dd", "b7", "ac", "ba", "06", "40", "f3", "6e", "75", "ba", "a0", "36", "ff", "17", "5e", "95", "77", "fa", "19", "96", "a2", "40", "2f", "b4", "1a", "f8", "83", "89", "23", "5c", "91", "7d", "6a", "c5", "fd", "2b", "87", "4a", "1d", "98", "a9", "16", "ec", "dc", "58", "5f", "7e", "57", "29", "53", "67", "17", "8b", "3e", "e5", "b3", "20", "93", "76", "5f", "22", "9b", "66", "c6", "0a", "f4", "64", "ac", "52", "3f", "91", "4e", "92"]
    static let arr3: [String] = ["f5", "8e", "d1", "99", "36", "25", "c5", "46", "48", "de", "34", "7f", "f8", "5b", "22", "d2", "13", "57", "81", "d6", "2d", "63", "86", "a9", "1f", "e2", "e4", "ad", "69", "07", "d7", "b2", "8d", "17", "13", "7c", "fa", "e2", "0c", "51", "b8", "21", "ea", "54", "72", "63", "cf", "86", "d9", "4e", "b4", "a4", "8f", "38", "3f", "7f", "00", "8f", "6f", "24", "a6", "0c", "da", "ce", "08", "79", "99", "b8", "e7", "b0", "9b", "c1", "8e", "75", "47", "63", "1d", "1e", "d4", "86", "30", "39", "a7", "a4", "be", "f9", "68", "1e", "7f", "cc", "2d", "c3", "75", "6c", "4c", "47", "6d", "8a", "f4", "f5", "75", "8f", "84", "d6", "35", "00", "31", "63", "3e", "b8", "04", "3d", "f1", "9d", "b2", "62", "ac", "5c", "26", "27", "62", "7e", "c3", "84", "66", "64", "a2", "66", "ab", "d2", "01", "42", "1a", "1e", "2d", "a7", "ea", "b0", "e6", "64", "12", "27", "36", "9f", "08", "49", "22", "72", "0d", "03", "6f", "a7", "1c", "d0", "05", "c9", "6f", "35", "fd", "ff", "42", "93", "91", "26", "29", "08", "96", "25", "be", "10", "f3", "bb", "f8", "6c", "e7", "fe", "c9", "00", "84", "28", "d6", "8d", "f6", "c3", "6d", "ae", "89", "e6", "b4", "fd", "6b", "e5", "3d", "0a", "4f", "00", "e8", "af", "f1", "5b", "d7", "58", "6d", "2c", "df", "0c", "15", "17", "81", "5d", "2c", "91", "f7", "db", "5b", "8f", "45", "75", "7d", "e6", "97", "d7", "65", "96", "62", "f9", "e9", "9c", "ef", "1c", "6a", "f2", "fa", "c8", "63", "4e", "ef", "cf", "64", "67", "4d", "f7", "fa", "b0", "57", "a7", "9d", "36", "eb", "ed", "c3", "99", "02", "38", "8f", "31"]
    static let arr4: [String] = ["26", "2e", "92", "04", "9e", "3b", "51", "af", "c9", "66", "48", "25", "88", "1b", "24", "ba", "97", "ae", "88", "05", "6e", "16", "b5", "59", "6c", "20", "f3", "07", "b3", "86", "28", "e0", "f7", "28", "a1", "7c", "ed", "f7", "7c", "f3", "ec", "65", "d5", "2c", "d4", "32", "51", "b7", "42", "2a", "69", "29", "aa", "04", "5a", "43", "ef", "e6", "70", "d8", "b9", "31", "16", "40", "d5", "1b", "c2", "47", "a6", "62", "c1", "1b", "c8", "b8", "91", "51", "c2", "f1", "88", "41", "f2", "e6", "21", "29", "8c", "d5", "76", "32", "e5", "b4", "41", "38", "11", "2b", "a8", "75", "35", "2c", "43", "7a", "ec", "0e", "b9", "ba", "64", "ab", "61", "c5", "f8", "b9", "82", "ad", "6c", "9a", "e4", "97", "08", "30", "84", "3f", "50", "e5", "89", "66", "39", "e2", "b2", "7f", "58", "ba", "de", "8d", "a2", "05", "68", "3a", "08", "78", "9f", "41", "88", "9a", "bb", "f1", "da", "e3", "51", "3d", "53", "60", "81", "f3", "52", "ed", "a2", "0c", "dd", "26", "b2", "a1", "05", "b9", "3d", "16", "f3", "33", "01", "1d", "8f", "b1", "33", "d7", "09", "c5", "cf", "f9", "a1", "b8", "13", "fb", "83", "d8", "da", "af", "a2", "e4", "55", "29", "16", "b7", "4a", "d8", "8c", "53", "c3", "c6", "1e", "05", "f8", "88", "f7", "ea", "e7", "02", "f0", "41", "18", "41", "8b", "27", "c3", "e7", "7d", "f7", "9c", "4d", "3a", "55", "52", "43", "da", "1c", "ff", "8f", "05", "ba", "8b", "ac", "79", "4a", "4b", "08", "32", "a1", "f9", "ef", "27", "d8", "84", "a3", "22", "4e", "10", "a6", "1d", "06", "da", "0c", "46", "3e", "db", "d3", "bd", "b1", "33", "99"]
    static let arr5: [String] = ["d7", "0e", "b3", "ef", "d0", "7e", "e3", "38", "1b", "ed", "a6", "78", "a0", "33", "07", "65", "f3", "84", "8c", "16", "8a", "5a", "eb", "58", "91", "86", "5b", "83", "65", "58", "16", "b1", "fb", "8d", "d0", "2f", "da", "b6", "73", "42", "3c", "f5", "6c", "92", "20", "26", "2c", "3e", "f6", "12", "3c", "07", "5a", "d3", "90", "0a", "32", "63", "29", "3e", "14", "32", "49", "51", "77", "ab", "b6", "6a", "a0", "ea", "6e", "30", "ab", "14", "5f", "a2", "4d", "8e", "48", "78", "2f", "c2", "00", "2f", "b4", "31", "c2", "82", "3b", "77", "ed", "b8", "98", "17", "ef", "08", "79", "38", "b9", "84", "1a", "09", "16", "e5", "49", "00", "c8", "42", "3e", "18", "23", "d6", "54", "0b", "1d", "11", "f2", "c1", "84", "88", "33", "36", "18", "be", "26", "d1", "c1", "8b", "5c", "76", "0a", "63", "a8", "78", "53", "07", "ae", "7f", "cd", "ec", "bf", "59", "9b", "33", "2b", "06", "ce", "25", "c5", "9f", "f1", "00", "d7", "31", "3b", "59", "44", "57", "1f", "71", "ba", "3c", "34", "a4", "44", "94", "e0", "8c", "7d", "53", "41", "7f", "d6", "24", "1b", "e5", "31", "20", "5e", "27", "0d", "dc", "fd", "2b", "1b", "a6", "6e", "ed", "ea", "bd", "2c", "3b", "b0", "52", "dc", "89", "f6", "79", "b0", "9b", "0a", "66", "b2", "fe", "88", "1c", "51", "69", "88", "20", "8b", "ab", "e8", "e0", "81", "1c", "65", "4a", "09", "9b", "e7", "6b", "1f", "9d", "6d", "0e", "be", "2b", "89", "07", "94", "a2", "29", "3d", "b9", "90", "d8", "8e", "24", "4f", "1f", "63", "21", "ec", "09", "14", "82", "74", "04", "59", "8a", "e4", "86", "94", "e1", "0a"]

    /// CONFIRMED: getHexByDecimal returns uppercase hex, even length (pads leading 0 if odd).
    public static func getHexByDecimal(_ value: Int) -> String {
        if value < 0 {
            return String(format: "%02hhX", Int8(truncatingIfNeeded: value))
        }
        if value == 0 { return "00" } // length must be even; 0 -> "0" then padded
        var n = value
        var out = ""
        let hexDigits = Array("0123456789ABCDEF")
        var i = 8
        while true {
            let nibble = n & 0xF
            out = String(hexDigits[nibble]) + out
            if n < 0x10 { break }
            n >>= 4
            i -= 1
            if i == 0 { break }
        }
        if out.count % 2 != 0 { out = "0" + out }
        return out
    }

    /// CONFIRMED: validateHex XORs all bytes, then returns getHexByDecimal(~xor & 0xFF).
    public static func validateHex(_ data: Data) -> String {
        var xor: UInt8 = 0
        for b in data { xor ^= b }
        let inv = ~xor
        return getHexByDecimal(Int(inv))
    }

    /// CONFIRMED: getCheckString builds 3 chunks from arr1-arr5.
    /// Each chunk: %02d(idx=random(5)+1) + getHexByDecimal(integerValue(%2i random 0-255)) + checkArr[idx-1][val]
    public static func getCheckString() -> String {
        let checkArr = [arr1, arr2, arr3, arr4, arr5]
        var result = ""
        for _ in 0..<3 {
            let idx = Int.random(in: 1...5)
            let idxStr = String(format: "%02d", idx)
            let val = Int.random(in: 0...255)
            let valStr = String(format: "%2i", val) // %2i as in decomp
            let hexVal = getHexByDecimal(val)
            let lookup = checkArr[idx - 1][val]
            result += idxStr + hexVal + lookup
        }
        return result
    }

    /// CONFIRMED frame: 55 + CMD + LEN + DATA + CHECKSUM(validateHex over frame bytes before checksum)
    public static func buildFrame(cmd: String, dataHex: String) -> Data? {
        let dataByteLen = dataHex.count / 2
        let lenHex = getHexByDecimal(dataByteLen)
        let frameNoChecksum = "55" + cmd + lenHex + dataHex
        guard let frameBytes = Data(hexString: frameNoChecksum) else { return nil }
        let checksum = validateHex(frameBytes)
        let fullHex = frameNoChecksum + checksum
        return Data(hexString: fullHex)
    }

    /// CONFIRMED: cmd "02" authenticationCMD uses getCheckString() as data.
    public static func buildAuthFrame() -> Data? {
        let authData = getCheckString()
        return buildFrame(cmd: "02", dataHex: authData)
    }

    /// CONFIRMED: cmd "37" getBikeBleDataCMD uses data "01".
    public static func buildTelemetryPollFrame() -> Data? {
        return buildFrame(cmd: "37", dataHex: "01")
    }

    /// CONFIRMED: checkResultWithData reads byte at offset 3 and returns true if == 0.
    public static func isSuccessResponse(_ data: Data) -> Bool {
        guard data.count > 3 else { return false }
        return data[data.index(data.startIndex, offsetBy: 3)] == 0
    }
}

public extension Data {
    init?(hexString: String) {
        let clean = hexString.filter { !$0.isWhitespace }
        guard clean.count % 2 == 0 else { return nil }
        var data = Data(capacity: clean.count / 2)
        var idx = clean.startIndex
        while idx < clean.endIndex {
            let next = clean.index(idx, offsetBy: 2)
            guard let b = UInt8(clean[idx..<next], radix: 16) else { return nil }
            data.append(b)
            idx = next
        }
        self = data
    }
    func hexEncodedString(separator: String = " ") -> String {
        map { String(format: "%02X", $0) }.joined(separator: separator)
    }
}
