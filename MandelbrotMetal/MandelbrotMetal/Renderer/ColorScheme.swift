import Foundation
import Metal

enum ColorSchemeType: Int, CaseIterable {
    case classic
    case fire
    case ocean
    case grayscale
    case rainbow
    
    var name: String {
        switch self {
        case .classic: return "Classic"
        case .fire: return "Fire"
        case .ocean: return "Ocean"
        case .grayscale: return "Grayscale"
        case .rainbow: return "Rainbow"
        }
    }
}

class ColorScheme {
    
    // Generate a color table for the given scheme
    static func generateColorTable(scheme: ColorSchemeType, size: Int, device: MTLDevice) -> MTLBuffer? {
        var colors = [SIMD4<Float>](repeating: SIMD4<Float>(0, 0, 0, 1), count: size)
        
        for i in 0..<size {
            let t = Float(i) / Float(size - 1)
            
            switch scheme {
            case .classic:
                // Classic blue-to-white gradient
                colors[i] = SIMD4<Float>(
                    0.5 + 0.5 * cos(3.0 + t * 15.0),
                    0.5 + 0.5 * cos(5.0 + t * 15.0),
                    0.5 + 0.5 * cos(7.0 + t * 15.0),
                    1.0
                )
                
            case .fire:
                // Fire gradient (black -> red -> yellow -> white)
                if t < 0.33 {
                    let s = t / 0.33
                    colors[i] = SIMD4<Float>(s, 0, 0, 1)
                } else if t < 0.66 {
                    let s = (t - 0.33) / 0.33
                    colors[i] = SIMD4<Float>(1, s, 0, 1)
                } else {
                    let s = (t - 0.66) / 0.34
                    colors[i] = SIMD4<Float>(1, 1, s, 1)
                }
                
            case .ocean:
                // Ocean gradient (deep blue -> cyan -> white)
                if t < 0.5 {
                    let s = t / 0.5
                    colors[i] = SIMD4<Float>(0, s, 1, 1)
                } else {
                    let s = (t - 0.5) / 0.5
                    colors[i] = SIMD4<Float>(s, 1, 1, 1)
                }
                
            case .grayscale:
                // Simple grayscale
                colors[i] = SIMD4<Float>(t, t, t, 1)
                
            case .rainbow:
                // Rainbow gradient
                colors[i] = SIMD4<Float>(
                    sin(t * Float.pi),
                    sin(t * Float.pi + Float.pi * 2/3),
                    sin(t * Float.pi + Float.pi * 4/3),
                    1.0
                )
                // Normalize to [0,1] range
                colors[i] = (colors[i] + 1) * 0.5
            }
        }
        
        // Set the first color to black (for points inside the set)
        colors[0] = SIMD4<Float>(0, 0, 0, 1)
        
        // Create a Metal buffer from the color table
        let bufferSize = MemoryLayout<SIMD4<Float>>.stride * size
        return device.makeBuffer(bytes: colors, length: bufferSize, options: [])
    }
} 