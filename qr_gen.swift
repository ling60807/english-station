// 二维码生成（macOS 自带 Core Image，无需额外安装）
// 用法: swift qr_gen.swift <内容> <输出png路径>
import Foundation
import CoreImage
import AppKit

func generateQR(_ text: String, to path: String) {
    guard let data = text.data(using: .utf8),
          let filter = CIFilter(name: "CIQRCodeGenerator") else {
        print("ERROR: 无法创建二维码生成器")
        return
    }
    filter.setValue(data, forKey: "inputMessage")
    filter.setValue("M", forKey: "inputCorrectionLevel")
    guard let out = filter.outputImage else {
        print("ERROR: 无法生成二维码图像")
        return
    }
    let scale: CGFloat = 12
    let scaled = out.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
    let rep = NSCIImageRep(ciImage: scaled)
    let img = NSImage(size: rep.size)
    img.addRepresentation(rep)
    guard let tiff = img.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiff),
          let png = bitmap.representation(using: .png, properties: [:]) else {
        print("ERROR: 无法写入 PNG")
        return
    }
    do {
        try png.write(to: URL(fileURLWithPath: path))
        print("OK: \(path)")
    } catch {
        print("ERROR: \(error)")
    }
}

let args = CommandLine.arguments
if args.count >= 3 {
    generateQR(args[1], to: args[2])
} else {
    print("用法: swift qr_gen.swift <内容> <输出png路径>")
}
