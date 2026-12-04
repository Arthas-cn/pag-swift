/// 非主 actor 的共同场景求值入口；消费一次性准备资源，输出已支持内容的完整计划。
enum FramePlanner {
    /// 从已准备快照生成计划；不重建静态路径或触碰 drawable，取消保留 CancellationError。
    @concurrent static func prepare(_ scene: PreparedScene, at time: PAGTime,
                                     targetSize: PAGSize, scale: Double, mode: PAGScaleMode,
                                     maximumBytes: Int = 64 * 1024 * 1024,
                                     isPlaying: Bool = false,
                                     auxiliaryTime: PAGTime = .zero,
                                     imageAnimationTime: PAGTime = .zero,
                                     waitsForAnimatedImages: Bool = true) async throws -> PreparedFrame {
        try Task.checkCancellation()
        // 在提交资源准备或构造预算之前拒绝无效上限。
        guard maximumBytes > 0 else { throw PAGError.invalidArgument("maximumFramePlanBytes") }
        let composition = scene.composition
        // 非阻塞播放仍需保活动态素材，供后续逐帧准备复用。
        if !waitsForAnimatedImages {
            try await scene.animatedImages?.retainMaterials(scene.animatedMaterialIDs, isPlaying: isPlaying)
        }
        let sample = try SceneTiming.root(at: time, in: composition.storage)
        let display = try DisplayTransform(contentSize: composition.size, targetSize: targetSize, scale: scale, mode: mode)
        var builder = FramePlanBuilder(scene: scene, time: sample, display: display,
                                       budget: FramePlanBudget(limit: maximumBytes), isPlaying: isPlaying,
                                       auxiliaryTime: auxiliaryTime, imageAnimationTime: imageAnimationTime,
                                       waitsForAnimatedImages: waitsForAnimatedImages)
        return try await builder.build()
    }
}
