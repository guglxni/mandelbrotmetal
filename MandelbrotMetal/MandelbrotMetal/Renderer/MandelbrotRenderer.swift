import MetalKit

class MandelbrotRenderer: NSObject, MTKViewDelegate {
    
    // Metal objects
    let device: MTLDevice
    let commandQueue: MTLCommandQueue
    private var pipelineState: MTLComputePipelineState!
    
    /// Called after each frame completes on the GPU. Parameters: (gpuTimeMs, threadgroupsX, threadgroupsY)
    var onFrameCompleted: ((Double, Int, Int) -> Void)?
    
    // Buffers and textures
    private var parametersBuffer: MTLBuffer!
    private var colorTableBuffer: MTLBuffer!
    private var outputTexture: MTLTexture?
    
    // Mandelbrot parameters
    private var viewportX: Double = -0.5
    private var viewportY: Double = 0.0
    private var viewportScale: Double = 2.5
    private var maxIterations: Int = 100
    private var useSmoothing: Bool = true
    // High-precision toggle removed — Metal float32 is already sufficient
    // for the zoom levels this app targets (matching report scope).
    private var colorScheme: ColorSchemeType = .classic
    
    // Color table
    private let colorTableSize = 1024
    
    // Struct to match the parameters buffer in the shader
    private struct MandelbrotParameters {
        var viewportX: Float
        var viewportY: Float
        var viewportScale: Float
        var maxIterations: UInt32
        var width: UInt32
        var height: UInt32
        var colorTableSize: UInt32
        var useSmoothing: UInt32
    }
    
    init(metalView: MTKView) throws {
        guard let device = metalView.device else {
            throw NSError(domain: "MandelbrotRenderer", code: -1, userInfo: [NSLocalizedDescriptionKey: "MTKView has no device"])
        }
        
        self.device = device
        
        guard let queue = device.makeCommandQueue() else {
            throw NSError(domain: "MandelbrotRenderer", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create command queue"])
        }
        
        self.commandQueue = queue
        
        super.init()
        
        // Configure the view
        metalView.colorPixelFormat = .bgra8Unorm
        metalView.framebufferOnly = false  // We need to sample from the framebuffer
        
        // Set up Metal resources
        try setupPipeline()
        createBuffers()
    }
    
    private func setupPipeline() throws {
        // Load the shader library
        guard let library = device.makeDefaultLibrary() else {
            throw NSError(domain: "MandelbrotRenderer", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to create default library"])
        }
        
        // Get the compute functions
        guard let kernelFunction = library.makeFunction(name: "mandelbrotKernel") else {
            throw NSError(domain: "MandelbrotRenderer", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to find kernel function"])
        }
        
        pipelineState = try device.makeComputePipelineState(function: kernelFunction)
    }
    
    private func createBuffers() {
        // Create parameters buffer
        var parameters = MandelbrotParameters(
            viewportX: Float(viewportX),
            viewportY: Float(viewportY),
            viewportScale: Float(viewportScale),
            maxIterations: UInt32(maxIterations),
            width: 0,  // Will be set in draw
            height: 0,  // Will be set in draw
            colorTableSize: UInt32(colorTableSize),
            useSmoothing: useSmoothing ? 1 : 0
        )
        
        let bufferSize = MemoryLayout<MandelbrotParameters>.size
        parametersBuffer = device.makeBuffer(bytes: &parameters, length: bufferSize, options: [])
        
        // Create color table buffer
        colorTableBuffer = ColorScheme.generateColorTable(scheme: colorScheme, size: colorTableSize, device: device)
    }
    
    // Update the Mandelbrot parameters
    func updateParameters(viewportX: Double, viewportY: Double, scale: Double, maxIterations: Int) {
        self.viewportX = viewportX
        self.viewportY = viewportY
        self.viewportScale = scale
        self.maxIterations = maxIterations
        
        // Update the parameters buffer
        if let buffer = parametersBuffer {
            let parameters = MandelbrotParameters(
                viewportX: Float(viewportX),
                viewportY: Float(viewportY),
                viewportScale: Float(viewportScale),
                maxIterations: UInt32(maxIterations),
                width: UInt32(outputTexture?.width ?? 0),
                height: UInt32(outputTexture?.height ?? 0),
                colorTableSize: UInt32(colorTableSize),
                useSmoothing: useSmoothing ? 1 : 0
            )
            
            let bufferPointer = buffer.contents().bindMemory(to: MandelbrotParameters.self, capacity: 1)
            bufferPointer.pointee = parameters
        }
    }
    
    // Update rendering options
    func updateRenderingOptions(useSmoothing: Bool, colorScheme: ColorSchemeType) {
        self.useSmoothing = useSmoothing
        
        // Only regenerate the color table if the scheme has changed
        if self.colorScheme != colorScheme {
            self.colorScheme = colorScheme
            colorTableBuffer = ColorScheme.generateColorTable(scheme: colorScheme, size: colorTableSize, device: device)
        }
        
        // Update the parameters buffer
        if let buffer = parametersBuffer {
            let parameters = MandelbrotParameters(
                viewportX: Float(viewportX),
                viewportY: Float(viewportY),
                viewportScale: Float(viewportScale),
                maxIterations: UInt32(maxIterations),
                width: UInt32(outputTexture?.width ?? 0),
                height: UInt32(outputTexture?.height ?? 0),
                colorTableSize: UInt32(colorTableSize),
                useSmoothing: useSmoothing ? 1 : 0
            )
            
            let bufferPointer = buffer.contents().bindMemory(to: MandelbrotParameters.self, capacity: 1)
            bufferPointer.pointee = parameters
        }
    }
    
    // MARK: - MTKViewDelegate
    
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {
        // Create a new texture descriptor
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: view.colorPixelFormat,
            width: Int(size.width),
            height: Int(size.height),
            mipmapped: false
        )
        textureDescriptor.usage = [.shaderRead, .shaderWrite]
        textureDescriptor.storageMode = .private
        
        // Create the output texture
        outputTexture = device.makeTexture(descriptor: textureDescriptor)
        
        // Update the parameters buffer with the new size
        if let buffer = parametersBuffer {
            let parameters = MandelbrotParameters(
                viewportX: Float(viewportX),
                viewportY: Float(viewportY),
                viewportScale: Float(viewportScale),
                maxIterations: UInt32(maxIterations),
                width: UInt32(size.width),
                height: UInt32(size.height),
                colorTableSize: UInt32(colorTableSize),
                useSmoothing: useSmoothing ? 1 : 0
            )
            
            let bufferPointer = buffer.contents().bindMemory(to: MandelbrotParameters.self, capacity: 1)
            bufferPointer.pointee = parameters
        }
    }
    
    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable,
              let commandBuffer = commandQueue.makeCommandBuffer(),
              let outputTexture = outputTexture,
              let parametersBuffer = parametersBuffer,
              let colorTableBuffer = colorTableBuffer else {
            return
        }
        
        // Create a compute command encoder
        guard let computeEncoder = commandBuffer.makeComputeCommandEncoder() else {
            return
        }
        
        // Select the appropriate pipeline state based on options
        computeEncoder.setComputePipelineState(pipelineState)
        
        // Set the parameters buffer
        computeEncoder.setBuffer(parametersBuffer, offset: 0, index: 0)
        
        // Set the color table buffer
        computeEncoder.setBuffer(colorTableBuffer, offset: 0, index: 1)
        
        // Set the output texture
        computeEncoder.setTexture(outputTexture, index: 0)
        
        // Calculate the thread group size and count.
        // 16×16 = 256 threads per group, matching Apple GPU wavefront sizes
        // and aligning with the report's grid-block-thread mapping discussion.
        let threadGroupSize = MTLSize(width: 16, height: 16, depth: 1)
        let tgX = (outputTexture.width + threadGroupSize.width - 1) / threadGroupSize.width
        let tgY = (outputTexture.height + threadGroupSize.height - 1) / threadGroupSize.height
        let threadGroups = MTLSize(width: tgX, height: tgY, depth: 1)
        
        // Dispatch the compute command
        computeEncoder.dispatchThreadgroups(threadGroups, threadsPerThreadgroup: threadGroupSize)
        
        // End the compute encoding
        computeEncoder.endEncoding()
        
        // Create a blit command encoder to copy the output texture to the drawable
        if let blitEncoder = commandBuffer.makeBlitCommandEncoder() {
            blitEncoder.copy(from: outputTexture, to: drawable.texture)
            blitEncoder.endEncoding()
        }
        
        // Capture GPU timing and report back for the performance overlay
        commandBuffer.addCompletedHandler { [weak self] buffer in
            guard let self = self else { return }
            let gpuTime = Double(buffer.gpuEndTime - buffer.gpuStartTime) * 1000.0
            self.onFrameCompleted?(gpuTime, tgX, tgY)
        }
        
        // Present the drawable and commit the command buffer
        commandBuffer.present(drawable)
        commandBuffer.commit()
    }
} 