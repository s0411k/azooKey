import SwiftUI

struct KeyBackground: View {
    var backgroundColor: Color
    var borderColor: Color
    var borderWidth: CGFloat
    var size: CGSize
    var shadow: (color: Color, radius: CGFloat, x: CGFloat, y: CGFloat)
    var blendMode: BlendMode

    /// 自分用デザイン: ちゅるんとした丸みと、上のほうの光沢
    private var cornerRadius: CGFloat { 16 }

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeAndFill(
                fillContent: self.backgroundColor,
                strokeContent: self.borderColor,
                lineWidth: self.borderWidth
            )
            .overlay {
                // 上半分の光沢グラデーション
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.98),
                                Color.white.opacity(0.45),
                                Color.white.opacity(0.0),
                            ],
                            startPoint: .top,
                            endPoint: .center
                        )
                    )
                    .padding(2)
            }
            .overlay {
                // 下側の反射でぷっくりした厚みを出す
                RoundedRectangle(cornerRadius: cornerRadius)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color.white.opacity(0.0),
                                Color.white.opacity(0.35),
                            ],
                            startPoint: .center,
                            endPoint: .bottom
                        )
                    )
                    .padding(2)
            }
            .overlay {
                // 内側の細いハイライトでガラスの縁を出す
                RoundedRectangle(cornerRadius: cornerRadius)
                    .stroke(Color.white.opacity(0.9), lineWidth: 1)
                    .padding(1)
            }
            .frame(width: self.size.width, height: self.size.height)
            .compositingGroup()
            .shadow(
                color: self.shadow.color,
                radius: self.shadow.radius,
                x: self.shadow.x,
                y: self.shadow.y
            )
            .blendMode(self.blendMode)
    }
}
