import Cocoa
import MetalKit
import UniformTypeIdentifiers

class MandelbrotViewController: NSViewController {
    
    private var metalView: MTKView!
    private var renderer: MandelbrotRenderer!
    
    // Mandelbrot parameters
    private var viewportX: Double = -0.5
    private var viewportY: Double = 0.0
    private var viewportScale: Double = 2.5
    private var maxIterations: Int = 100
    
    // Rendering options
    private var useSmoothing: Bool = true
    private var colorScheme: ColorSchemeType = .classic
    
    // Interaction state
    private var isDragging = false
    private var lastMousePosition: NSPoint?
    
    // UI elements
    private var iterationSlider: NSSlider!
    private var iterationLabel: NSTextField!
    private var colorSchemePopup: NSPopUpButton!
    private var smoothingCheckbox: NSButton!
    private var statsLabel: NSTextField!
    
    override func loadView() {
        view = NSView(frame: NSRect(x: 0, y: 0, width: 1024, height: 768))
    }
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        setupMetalView()
        setupControls()
    }
    
    private func setupMetalView() {
        // Create a Metal device
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Metal is not supported on this device")
        }
        
        // Create the Metal view
        metalView = MTKView(frame: view.bounds, device: device)
        metalView.autoresizingMask = [.width, .height]
        metalView.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 1)
        metalView.framebufferOnly = true
        metalView.enableSetNeedsDisplay = true
        view.addSubview(metalView)
        
        // Create the renderer
        do {
            renderer = try MandelbrotRenderer(metalView: metalView)
            metalView.delegate = renderer
            
            // Performance overlay — maps to the report's timing/occupancy analysis section
            renderer.onFrameCompleted = { [weak self] gpuTime, tgX, tgY in
                guard let self = self else { return }
                let res = "\(Int(self.metalView.drawableSize.width))×\(Int(self.metalView.drawableSize.height))"
                let text = "Res: \(res)  |  Threadgroups: \(tgX)×\(tgY)  |  GPU: \(String(format: "%.3f", gpuTime)) ms"
                DispatchQueue.main.async {
                    self.statsLabel?.stringValue = text
                }
            }
            
            // Set initial parameters
            updateRendererParameters()
        } catch {
            fatalError("Failed to create renderer: \(error.localizedDescription)")
        }
        
        // Performance stats overlay (bottom-right)
        statsLabel = NSTextField(frame: NSRect(x: 0, y: 0, width: 500, height: 18))
        statsLabel.isEditable = false
        statsLabel.isBordered = false
        statsLabel.backgroundColor = .clear
        statsLabel.textColor = .white
        statsLabel.font = NSFont.monospacedSystemFont(ofSize: 11, weight: .regular)
        statsLabel.alignment = .right
        statsLabel.autoresizingMask = [.minXMargin, .maxYMargin]
        statsLabel.stringValue = "Res: —  |  Threadgroups: —  |  GPU: — ms"
        view.addSubview(statsLabel)
        
        // Add gesture recognizers
        setupGestureRecognizers()
    }
    
    private func setupGestureRecognizers() {
        // Add mouse event handling
        let panGesture = NSPanGestureRecognizer(target: self, action: #selector(handlePan(_:)))
        metalView.addGestureRecognizer(panGesture)
        
        // Add magnification gesture for zooming
        let magnificationGesture = NSMagnificationGestureRecognizer(target: self, action: #selector(handleMagnification(_:)))
        metalView.addGestureRecognizer(magnificationGesture)
        
        // Add double-click to reset
        let doubleClickGesture = NSClickGestureRecognizer(target: self, action: #selector(handleDoubleClick(_:)))
        doubleClickGesture.numberOfClicksRequired = 2
        metalView.addGestureRecognizer(doubleClickGesture)
    }
    
    private func setupControls() {
        // Create a control panel
        let controlPanel = NSView(frame: NSRect(x: 10, y: 10, width: 250, height: 200))
        controlPanel.wantsLayer = true
        controlPanel.layer?.backgroundColor = CGColor(gray: 0.2, alpha: 0.7)
        controlPanel.layer?.cornerRadius = 8
        view.addSubview(controlPanel)
        
        // Add title label
        let titleLabel = NSTextField(frame: NSRect(x: 10, y: 170, width: 230, height: 20))
        titleLabel.stringValue = "Mandelbrot Controls"
        titleLabel.isEditable = false
        titleLabel.isBordered = false
        titleLabel.backgroundColor = .clear
        titleLabel.textColor = .white
        titleLabel.font = NSFont.boldSystemFont(ofSize: 14)
        titleLabel.alignment = .center
        controlPanel.addSubview(titleLabel)
        
        // Add iteration slider
        iterationSlider = NSSlider(frame: NSRect(x: 10, y: 130, width: 180, height: 20))
        iterationSlider.minValue = 10
        iterationSlider.maxValue = 1000
        iterationSlider.doubleValue = Double(maxIterations)
        iterationSlider.target = self
        iterationSlider.action = #selector(iterationSliderChanged(_:))
        iterationSlider.tag = 101
        controlPanel.addSubview(iterationSlider)
        
        // Add iteration label
        iterationLabel = NSTextField(frame: NSRect(x: 10, y: 150, width: 180, height: 20))
        iterationLabel.stringValue = "Iterations: \(maxIterations)"
        iterationLabel.isEditable = false
        iterationLabel.isBordered = false
        iterationLabel.backgroundColor = .clear
        iterationLabel.textColor = .white
        iterationLabel.tag = 100
        controlPanel.addSubview(iterationLabel)
        
        // Add color scheme popup
        let colorSchemeLabel = NSTextField(frame: NSRect(x: 10, y: 110, width: 100, height: 20))
        colorSchemeLabel.stringValue = "Color Scheme:"
        colorSchemeLabel.isEditable = false
        colorSchemeLabel.isBordered = false
        colorSchemeLabel.backgroundColor = .clear
        colorSchemeLabel.textColor = .white
        controlPanel.addSubview(colorSchemeLabel)
        
        colorSchemePopup = NSPopUpButton(frame: NSRect(x: 110, y: 110, width: 130, height: 20))
        for scheme in ColorSchemeType.allCases {
            colorSchemePopup.addItem(withTitle: scheme.name)
        }
        colorSchemePopup.selectItem(at: colorScheme.rawValue)
        colorSchemePopup.target = self
        colorSchemePopup.action = #selector(colorSchemeChanged(_:))
        controlPanel.addSubview(colorSchemePopup)
        
        // Add smoothing checkbox
        smoothingCheckbox = NSButton(frame: NSRect(x: 10, y: 80, width: 230, height: 20))
        smoothingCheckbox.title = "Use Smooth Coloring"
        smoothingCheckbox.setButtonType(.switch)
        smoothingCheckbox.state = useSmoothing ? .on : .off
        smoothingCheckbox.target = self
        smoothingCheckbox.action = #selector(smoothingChanged(_:))
        controlPanel.addSubview(smoothingCheckbox)
        
        // Add reset button
        let resetButton = NSButton(frame: NSRect(x: 10, y: 10, width: 230, height: 30))
        resetButton.title = "Reset View"
        resetButton.bezelStyle = .rounded
        resetButton.target = self
        resetButton.action = #selector(resetView)
        controlPanel.addSubview(resetButton)
        
        // Add save image button
        let saveButton = NSButton(frame: NSRect(x: 10, y: 40, width: 230, height: 20))
        saveButton.title = "Save Image"
        saveButton.bezelStyle = .rounded
        saveButton.target = self
        saveButton.action = #selector(saveImage)
        controlPanel.addSubview(saveButton)
    }
    
    private func updateRendererParameters() {
        renderer.updateParameters(
            viewportX: viewportX,
            viewportY: viewportY,
            scale: viewportScale,
            maxIterations: maxIterations
        )
        
        renderer.updateRenderingOptions(
            useSmoothing: useSmoothing,
            colorScheme: colorScheme
        )
        
        metalView.setNeedsDisplay(metalView.bounds)
    }
    
    // MARK: - Actions
    
    @objc private func iterationSliderChanged(_ sender: NSSlider) {
        maxIterations = Int(sender.doubleValue)
        iterationLabel.stringValue = "Iterations: \(maxIterations)"
        updateRendererParameters()
    }
    
    @objc private func colorSchemeChanged(_ sender: NSPopUpButton) {
        if let selectedScheme = ColorSchemeType(rawValue: sender.indexOfSelectedItem) {
            colorScheme = selectedScheme
            updateRendererParameters()
        }
    }
    
    @objc private func smoothingChanged(_ sender: NSButton) {
        useSmoothing = (sender.state == .on)
        updateRendererParameters()
    }
    
    @objc private func handlePan(_ gesture: NSPanGestureRecognizer) {
        let translation = gesture.translation(in: metalView)
        
        // Convert screen coordinates to Mandelbrot coordinates
        let dx = Double(translation.x) * viewportScale / Double(metalView.bounds.width)
        let dy = Double(translation.y) * viewportScale / Double(metalView.bounds.height)
        
        viewportX -= dx
        viewportY += dy  // Y is inverted in screen coordinates
        
        gesture.setTranslation(.zero, in: metalView)
        updateRendererParameters()
    }
    
    @objc private func handleMagnification(_ gesture: NSMagnificationGestureRecognizer) {
        if gesture.state == .changed || gesture.state == .ended {
            let magnification = gesture.magnification
            
            // Get the point in view coordinates where the gesture is centered
            let location = gesture.location(in: metalView)
            
            // Convert to normalized coordinates (-1 to 1)
            let normalizedX = (Double(location.x) / Double(metalView.bounds.width)) * 2.0 - 1.0
            let normalizedY = 1.0 - (Double(location.y) / Double(metalView.bounds.height)) * 2.0
            
            // Calculate the point in Mandelbrot coordinates
            let mandelbrotX = viewportX + normalizedX * viewportScale / 2.0
            let mandelbrotY = viewportY + normalizedY * viewportScale / 2.0
            
            // Apply zoom
            let zoomFactor = 1.0 - magnification
            viewportScale *= zoomFactor
            
            // Adjust the viewport center to keep the gesture point fixed
            viewportX = mandelbrotX - normalizedX * viewportScale / 2.0
            viewportY = mandelbrotY - normalizedY * viewportScale / 2.0
            
            // Reset the gesture's magnification
            gesture.magnification = 0
            
            updateRendererParameters()
        }
    }
    
    @objc private func handleDoubleClick(_ gesture: NSClickGestureRecognizer) {
        // Get the point in view coordinates where the double-click occurred
        let location = gesture.location(in: metalView)
        
        // Convert to normalized coordinates (-1 to 1)
        let normalizedX = (Double(location.x) / Double(metalView.bounds.width)) * 2.0 - 1.0
        let normalizedY = 1.0 - (Double(location.y) / Double(metalView.bounds.height)) * 2.0
        
        // Calculate the point in Mandelbrot coordinates
        let mandelbrotX = viewportX + normalizedX * viewportScale / 2.0
        let mandelbrotY = viewportY + normalizedY * viewportScale / 2.0
        
        // Zoom in to this point
        viewportX = mandelbrotX
        viewportY = mandelbrotY
        viewportScale *= 0.5
        
        updateRendererParameters()
    }
    
    @objc private func resetView() {
        viewportX = -0.5
        viewportY = 0.0
        viewportScale = 2.5
        maxIterations = 100
        useSmoothing = true
        colorScheme = .classic
        
        // Update UI controls
        iterationSlider.doubleValue = Double(maxIterations)
        iterationLabel.stringValue = "Iterations: \(maxIterations)"
        colorSchemePopup.selectItem(at: colorScheme.rawValue)
        smoothingCheckbox.state = useSmoothing ? .on : .off
        
        updateRendererParameters()
    }
    
    @objc private func saveImage() {
        // Create a save panel
        let savePanel = NSSavePanel()
        savePanel.allowedContentTypes = [UTType(filenameExtension: "bmp")!]
        savePanel.nameFieldStringValue = "mandelbrot.bmp"
        
        savePanel.beginSheetModal(for: view.window!) { response in
            if response == .OK, let url = savePanel.url {
                self.captureAndSaveImage(to: url)
            }
        }
    }
    
    private func captureAndSaveImage(to url: URL) {
        // Ensure we have a valid Metal texture
        guard let texture = metalView.currentDrawable?.texture else {
            print("Failed to get texture for screenshot")
            return
        }
        
        // Create a command buffer
        guard let commandBuffer = renderer.commandQueue.makeCommandBuffer() else {
            print("Failed to create command buffer")
            return
        }
        
        // Create a CPU-accessible texture to copy to
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: texture.pixelFormat,
            width: texture.width,
            height: texture.height,
            mipmapped: false
        )
        textureDescriptor.usage = .shaderRead
        textureDescriptor.storageMode = .shared
        
        guard let cpuTexture = renderer.device.makeTexture(descriptor: textureDescriptor) else {
            print("Failed to create CPU texture")
            return
        }
        
        // Create a blit command encoder to copy the texture
        guard let blitEncoder = commandBuffer.makeBlitCommandEncoder() else {
            print("Failed to create blit encoder")
            return
        }
        
        // Copy from GPU to CPU-accessible texture
        blitEncoder.copy(from: texture, to: cpuTexture)
        blitEncoder.endEncoding()
        
        // Execute the command buffer
        commandBuffer.commit()
        commandBuffer.waitUntilCompleted()
        
        // Create a Core Graphics context
        let bytesPerRow = texture.width * 4
        let region = MTLRegionMake2D(0, 0, texture.width, texture.height)
        
        var imageBytes = [UInt8](repeating: 0, count: texture.width * texture.height * 4)
        cpuTexture.getBytes(&imageBytes, bytesPerRow: bytesPerRow, from: region, mipmapLevel: 0)
        
        // Convert RGBA → BGRA and write as a 32-bit BMP (matches report BMP output requirement)
        var bmpData = imageBytes
        for i in stride(from: 0, to: bmpData.count, by: 4) {
            bmpData.swapAt(i, i + 2) // Swap R and B
        }
        
        let bmpURL = url.deletingPathExtension().appendingPathExtension("bmp")
        writeBMP(width: texture.width, height: texture.height, rgbaPixels: bmpData, to: bmpURL)
    }
    
    /// Writes an uncompressed 32-bit BMP file (BGRA) from raw RGBA bytes.
    /// The RV College report explicitly references BMP output.
    private func writeBMP(width: Int, height: Int, rgbaPixels: [UInt8], to url: URL) {
        let bytesPerPixel = 4
        let rowSize = width * bytesPerPixel
        let imageSize = rowSize * height
        let fileHeaderSize = 14
        let dibHeaderSize = 40
        let fileSize = fileHeaderSize + dibHeaderSize + imageSize
        
        var data = Data(capacity: fileSize)
        
        // BITMAPFILEHEADER (14 bytes)
        data.append(contentsOf: [0x42, 0x4D]) // "BM"
        data.append(UInt32(fileSize))         // File size
        data.append(UInt32(0))                // Reserved
        data.append(UInt32(fileHeaderSize + dibHeaderSize)) // Offset to pixel data
        
        // BITMAPINFOHEADER (40 bytes)
        data.append(UInt32(dibHeaderSize))    // Header size
        data.append(Int32(width))             // Width
        data.append(Int32(height))            // Height
        data.append(UInt16(1))                // Planes
        data.append(UInt16(32))               // Bits per pixel (BGRA)
        data.append(UInt32(0))                // Compression (BI_RGB = none)
        data.append(UInt32(imageSize))        // Image size
        data.append(UInt32(2835))             // X pixels per meter (~72 DPI)
        data.append(UInt32(2835))             // Y pixels per meter (~72 DPI)
        data.append(UInt32(0))                // Colors in color table
        data.append(UInt32(0))                // Important colors
        
        // Pixel data (bottom-up row order for positive height)
        for y in (0..<height).reversed() {
            let rowStart = y * rowSize
            data.append(contentsOf: rgbaPixels[rowStart..<rowStart + rowSize])
        }
        
        do {
            try data.write(to: url)
            print("BMP saved to \(url.path)")
        } catch {
            print("Failed to save BMP: \(error)")
        }
    }
}

// MARK: - Data Extensions for BMP Writing

private extension Data {
    mutating func append(_ value: UInt16) {
        append(contentsOf: [UInt8(value & 0xFF), UInt8((value >> 8) & 0xFF)])
    }
    mutating func append(_ value: UInt32) {
        append(contentsOf: [
            UInt8(value & 0xFF),
            UInt8((value >> 8) & 0xFF),
            UInt8((value >> 16) & 0xFF),
            UInt8((value >> 24) & 0xFF)
        ])
    }
    mutating func append(_ value: Int32) {
        append(UInt32(bitPattern: value))
    }
} 