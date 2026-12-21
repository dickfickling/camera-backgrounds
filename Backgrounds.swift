import AppKit
import ImageIO
import UniformTypeIdentifiers

// The camera daemon can only read images inside this Apple group container.
let backgroundsFolder = URL.homeDirectory
    .appending(path: "Library/Group Containers/group.com.apple.portrait.BackgroundReplacement/images")

enum BackgroundError: LocalizedError {
    case unreadable(String)
    case privateFunctionMissing

    var errorDescription: String? {
        switch self {
        case .unreadable(let name): "Cannot read \(name)"
        case .privateFunctionMissing: "This macOS version no longer has the private camera background function"
        }
    }
}

func importImage(from source: URL, into folder: URL = backgroundsFolder) throws -> String {
    // Images wider than 1920 render with a green strip.
    let options = [
        kCGImageSourceCreateThumbnailFromImageAlways: true,
        kCGImageSourceCreateThumbnailWithTransform: true,
        kCGImageSourceThumbnailMaxPixelSize: 1920,
    ] as CFDictionary
    let data = NSMutableData()
    guard let imageSource = CGImageSourceCreateWithURL(source as CFURL, nil),
          let image = CGImageSourceCreateThumbnailAtIndex(imageSource, 0, options),
          let destination = CGImageDestinationCreateWithData(data, UTType.heic.identifier as CFString, 1, nil)
    else { throw BackgroundError.unreadable(source.lastPathComponent) }

    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else {
        throw BackgroundError.unreadable(source.lastPathComponent)
    }
    let name = UUID().uuidString + ".heic"
    try (data as Data).write(to: folder.appending(path: name))
    return name
}

func cameraAppIDs() -> Set<String> {
    let folders = ["/Applications", "/System/Applications", NSHomeDirectory() + "/Applications"]
    var ids: Set<String> = ["com.apple.FaceTime"]
    for folder in folders {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []
        for name in names where name.hasSuffix(".app") {
            let app = Bundle(path: folder + "/" + name)
            let usesCamera = app?.object(forInfoDictionaryKey: "NSCameraUsageDescription") != nil
            if usesCamera, let id = app?.bundleIdentifier { ids.insert(id) }
        }
    }
    return ids
}

func setBackground(_ image: URL) throws {
    typealias SetURL = @convention(c) (NSURL, NSString) -> Void
    let framework = "/System/Library/PrivateFrameworks/AVFCapture.framework/AVFCapture"
    guard let library = dlopen(framework, RTLD_NOW),
          let symbol = dlsym(library, "AVControlCenterVideoEffectsModuleSetBackgroundReplacementURL")
    else { throw BackgroundError.privateFunctionMissing }

    // Setting an unreadable file makes apps fall back to Apple's blue gradient.
    _ = try FileHandle(forReadingFrom: image)

    let set = unsafeBitCast(symbol, to: SetURL.self)
    for id in cameraAppIDs() {
        set(image as NSURL, id as NSString)
    }
}
