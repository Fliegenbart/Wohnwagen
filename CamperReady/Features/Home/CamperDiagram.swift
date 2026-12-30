import SwiftUI

/// Original, generic schematics. Numbered callouts correspond to the steps below the drawing.
struct CamperDiagram: View {
    let topic: CampTopic

    var body: some View {
        Canvas { context, size in
            context.scaleBy(x: size.width / 320, y: size.height / 164)
            let art = CampDrawing(canvas: context)
            art.draw(topic)
        }
        .aspectRatio(320 / 164, contentMode: .fit)
        .background(topic.color, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityHidden(true)
    }
}

private struct CampDrawing {
    var canvas: GraphicsContext
    let ink = AppTheme.petrol
    let blue = Color(red: 0.13, green: 0.47, blue: 0.68)
    let grey = AppTheme.sky
    let warm = Color(red: 0.85, green: 0.46, blue: 0.22)

    private func shape(_ path: Path, _ color: Color, outline: Bool = true) {
        canvas.fill(path, with: .color(color))
        if outline { canvas.stroke(path, with: .color(ink), lineWidth: 2.4) }
    }

    private func box(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat, _ color: Color) {
        shape(Path(roundedRect: CGRect(x: x, y: y, width: w, height: h), cornerRadius: r), color)
    }

    private func dot(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ color: Color, outline: Bool = true) {
        shape(Path(ellipseIn: CGRect(x: x-r, y: y-r, width: 2*r, height: 2*r)), color, outline: outline)
    }

    private func line(_ points: [(CGFloat, CGFloat)], _ width: CGFloat = 2.5, _ color: Color? = nil) {
        var path = Path()
        path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
        canvas.stroke(path, with: .color(color ?? ink), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
    }

    private func mark(_ i: Int, _ x: CGFloat, _ y: CGFloat) {
        dot(x, y, 12, ink, outline: false)
        canvas.draw(Text(String(i)).font(.system(size: 14, weight: .bold)).foregroundColor(.white), at: CGPoint(x: x, y: y))
    }

    private func symbol(_ name: String, _ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ color: Color) {
        canvas.draw(Text(Image(systemName: name)).font(.system(size: size)).foregroundColor(color), at: CGPoint(x: x, y: y))
    }

    func draw(_ topic: CampTopic) {
        line([(32,136),(288,136)], 2, ink.opacity(0.25))
        switch topic {
        case .water:
            box(29,40,90,90,14,.white)
            box(36,33,76,15,6,grey)
            dot(74,85,31,blue)
            dot(74,85,24,.white)
            symbol("drop.fill",74,85,24,blue)
            line([(119,92),(147,92),(147,110),(178,110)],8,ink)
            line([(119,92),(147,92),(147,110),(178,110)],4,blue)
            box(176,63,108,70,12,.white)
            box(207,53,41,10,3,grey)
            box(182,86,96,41,8,AppTheme.sky)
            for x in [199,227,255] as [CGFloat] { line([(x,101),(x+9,101)],2,blue) }
            mark(1,28,30); mark(2,278,52)
        case .power:
            box(42,27,73,109,8,grey)
            box(36,19,85,16,6,.white)
            box(52,42,52,47,5,.white)
            dot(78,66,17,blue)
            line([(78,68),(78,115),(96,124),(136,124),(154,109),(154,91),(196,91)],9,ink)
            line([(78,68),(78,115),(96,124),(136,124),(154,109),(154,91),(196,91)],4,warm)
            box(181,74,34,34,6,grey)
            box(202,61,51,60,8,blue)
            dot(251,91,31,blue); dot(251,91,24,.white)
            for p in [(241.0,84.0),(261,84),(251,103)] { dot(p.0,p.1,4,ink) }
            symbol("bolt.fill",77,105,14,ink)
            mark(1,31,43); mark(2,274,49)
        case .toilet:
            box(34,80,74,53,11,grey)
            box(47,32,55,61,15,.white)
            box(24,62,88,27,12,.white)
            box(21,54,94,12,6,grey)
            line([(49,95),(94,95),(104,90)],5)
            symbol("arrow.right",139,96,24,ink)
            box(182,49,66,34,7,grey)
            box(222,28,26,45,6,grey)
            box(218,22,34,16,5,warm)
            box(166,65,112,65,12,.white)
            box(178,76,45,12,5,grey)
            box(175,106,94,15,5,grey)
            dot(251,84,8,warm)
            dot(186,128,7,ink); dot(258,128,7,ink)
            mark(1,32,100); mark(2,267,32)
        case .gas:
            box(38,22,104,113,8,.white)
            box(45,28,90,101,6,grey)
            box(70,43,40,39,7,.white)
            line([(85,51),(95,51)],5,warm)
            box(59,64,62,60,17,AppTheme.coral)
            box(62,115,56,11,4,.white)
            symbol("flame.fill",90,88,24,ink)
            box(173,47,109,82,8,.white)
            for y in [62,78,94,110] as [CGFloat] { line([(186,y),(269,y)],6) }
            mark(1,34,30); mark(2,278,34)
        case .heat:
            box(35,32,156,100,14,ink)
            box(47,43,132,49,7,.white)
            symbol("thermometer.medium",71,67,24,warm)
            canvas.draw(Text("20 °C").font(.system(size: 24, weight: .medium, design: .rounded)).foregroundColor(ink), at: CGPoint(x: 125,y: 67))
            dot(113,111,15,grey); dot(113,111,10,.white)
            line([(56,111),(74,111)],3,.white)
            box(215,75,77,55,12,.white)
            for y in [87,102,117] as [CGFloat] { line([(227,y),(280,y)],5) }
            symbol("heat.waves",254,48,29,warm)
            mark(1,34,26); mark(2,281,62)
        }
    }
}
