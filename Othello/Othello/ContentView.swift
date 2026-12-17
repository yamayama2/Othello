import SwiftUI

struct ContentView: View {
    // 盤面の値は 0 が空き、1 が黒、2 が白。
    @State private var board = Self.initialBoard()
    @State private var turn = 1
    @State private var over = false
    @State private var notice = ""
    @State private var computer = true
    @State private var busy = false
    @State private var gameID = UUID()

    private let directions = [
        (-1, -1), (-1, 0), (-1, 1),
        (0, -1), (0, 1),
        (1, -1), (1, 0), (1, 1)
    ]

    static func initialBoard() -> [[Int]] {
        var b = Array(repeating: Array(repeating: 0, count: 8), count: 8)
        b[3][3] = 2
        b[4][4] = 2
        b[3][4] = 1
        b[4][3] = 1
        return b
    }

    // 8方向を調べ、自分の石で挟める相手の石を集める。
    private func flips(_ r: Int, _ c: Int, _ p: Int) -> [(Int, Int)] {
        guard board[r][c] == 0 else { return [] }
        var found: [(Int, Int)] = []

        for (dr, dc) in directions {
            var x = r + dr
            var y = c + dc
            var line: [(Int, Int)] = []

            while (0..<8).contains(x) && (0..<8).contains(y) && board[x][y] == 3 - p {
                line.append((x, y))
                x += dr
                y += dc
            }

            if (0..<8).contains(x) && (0..<8).contains(y) && board[x][y] == p {
                found += line
            }
        }

        return found
    }

    private func moves(_ p: Int) -> [(Int, Int)] {
        var result: [(Int, Int)] = []

        for r in 0..<8 {
            for c in 0..<8 {
                if !flips(r, c, p).isEmpty {
                    result.append((r, c))
                }
            }
        }

        return result
    }

    private func count(_ p: Int) -> Int {
        board.flatMap { $0 }.filter { $0 == p }.count
    }

    private func reset() {
        gameID = UUID()
        board = Self.initialBoard()
        turn = 1
        over = false
        busy = false
        notice = ""
    }

    private var result: String {
        let b = count(1), w = count(2)
        return b == w ? "引き分け" : (b > w ? "黒の勝ち！" : "白の勝ち！")
    }

    private func play(_ r: Int, _ c: Int) {
        guard !over && !busy else { return }
        let captured = flips(r, c, turn)
        guard !captured.isEmpty else { return }

        board[r][c] = turn
        for (x, y) in captured {
            board[x][y] = turn
        }

        // 相手が置けなければパスし、双方が置けなければ終局。
        let next = 3 - turn
        if !moves(next).isEmpty {
            turn = next
            notice = ""
        } else if !moves(turn).isEmpty {
            notice = next == 1 ? "黒はパス" : "白はパス"
        } else {
            over = true
            notice = ""
            return
        }

        if computer && turn == 2 {
            scheduleComputer()
        }
    }

    private func scheduleComputer() {
        busy = true
        let id = gameID

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            // 待機中にリセットされた場合は前の対局の手を打たない。
            guard id == self.gameID && self.computer && !self.over && self.turn == 2 else { return }
            self.busy = false
            if let move = self.moves(2).randomElement() {
                self.play(move.0, move.1)
            }
        }
    }

    private func cell(_ r: Int, _ c: Int) -> some View {
        Button {
            play(r, c)
        } label: {
            ZStack {
                Rectangle().fill(Color(red: 0.06, green: 0.46, blue: 0.29))

                if board[r][c] != 0 {
                    Circle()
                        .fill(board[r][c] == 1 ? Color.black : Color.white)
                        .padding(4)
                        .shadow(radius: 1)
                } else if !over && !busy && !flips(r, c, turn).isEmpty {
                    // 石を置けるマスに半透明の点を表示する。
                    Circle()
                        .fill(Color.white.opacity(0.35))
                        .padding(17)
                }
            }
            .aspectRatio(1, contentMode: .fit)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(r + 1)行\(c + 1)列")
    }

    private var grid: some View {
        VStack(spacing: 1) {
            ForEach(0..<8, id: \.self) { r in
                HStack(spacing: 1) {
                    ForEach(0..<8, id: \.self) { c in
                        cell(r, c)
                    }
                }
            }
        }
        .padding(4)
        .background(Color(red: 0.02, green: 0.25, blue: 0.15))
        .clipShape(RoundedRectangle(cornerRadius: 8))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("オセロ").font(.largeTitle.bold())

                HStack {
                    Label("黒 \(count(1))", systemImage: "circle.fill")
                    Spacer()
                    Label("白 \(count(2))", systemImage: "circle").foregroundStyle(.secondary)
                }
                .font(.title3.bold())

                Text(over ? result : (turn == 1 ? "黒の番" : "白の番"))
                    .font(.headline)

                if !notice.isEmpty {
                    Text(notice).foregroundStyle(.secondary)
                }

                grid

                Text("点のあるマスをタップ")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Toggle("コンピュータと対戦（白）", isOn: $computer)
                    .onChange(of: computer) { _ in
                        reset()
                    }

                Button("最初から") {
                    reset()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            .frame(maxWidth: 500)
        }
        .frame(maxWidth: .infinity)
        .onAppear {
            reset()
        }
    }
}
