#Requires AutoHotkey v2.0
#SingleInstance Force
#UseHook

; 左 Ctrl を独自の修飾キーとして使い、方向キー入力をまとめて変換する
;
; 役割:
;   - 左 Ctrl を一時的な「自前の修飾キー」として扱う
;   - I/J/K/L をナビゲーションキーに割り当てる
;   - Shift / Alt / Win を同時押ししたときに、通常移動・選択移動・Win補助・Alt補助を切り替える
;   - Ctrl + T で Windows Terminal を管理者権限で開く
;
; 実装上のポイント:
;   - 左 Ctrl + I/J/K/L は矢印単体。Ctrl 自体は送らない
;   - Win の押下は実キーだけを見る。GetKeyState の押しっぱなし誤認で矢印を Win+矢印にしない
;   - {Key down} は使わない。一度送ると次の Send が修飾を外せず、矢印単体に戻らない

; メニューマスクの既定は左 Ctrl。
; Win の上げ下げに Ctrl が混ざると、Win+Left/Right が
; Ctrl+Win+Left/Right（仮想デスクトップ切替）として消費される。
; vkE8 は未割り当てで、スタートメニューの抑制には使える。
A_MenuMaskKey := "vkE8"

lWinHeld := false
rWinHeld := false
needWinRelease := true

; OS 上だけ Win が下がっていると、次の矢印が Win+矢印になる。
; 実キーを離したあと、または起動時に一度だけ上げる。
ReleaseStuckWin() {
    global needWinRelease
    if !needWinRelease
        return
    SendInput("{Blind}{vkE8 down}{LWin up}{RWin up}{vkE8 up}")
    needWinRelease := false
}

SendBareArrow(directionText) {
    global lWinHeld, rWinHeld
    if !lWinHeld && !rWinHeld
        ReleaseStuckWin()

    ; Blind の明示的な up は、以前の {Ctrl down} で固定された Ctrl も外す。
    ; 外したままにすると Ctrl+C が壊れるので、矢印のあとで DownTemp に戻す。
    ; DownTemp は次の Send が再び外せる。{Ctrl down} は外せない。
    SendInput("{Blind}{LControl up}{RControl up}{" directionText "}")
    if GetKeyState("LControl", "P")
        SendInput("{Blind}{LControl DownTemp}")
}

SendWinDirection(directionText) {
    global lWinHeld, rWinHeld, needWinRelease
    needWinRelease := true
    winKey := rWinHeld && !lWinHeld ? "RWin" : "LWin"

    ; Ctrl を外してから Win+矢印にする。同じ入力列だと左右だけデスクトップ切替に取られる。
    SendEvent("{Blind}{LControl up}{RControl up}")
    Sleep(15)
    SendEvent("{Blind}{" winKey " DownTemp}")
    Sleep(40)
    SendEvent("{Blind}{" directionText "}")
    Sleep(20)
    if !lWinHeld && !rWinHeld
        ReleaseStuckWin()
    if GetKeyState("LControl", "P")
        SendEvent("{Blind}{LControl DownTemp}")
}

SendDirectionalInput(directionText) {
    global lWinHeld, rWinHeld

    if GetKeyState("Shift", "P") {
        SendInput("{Blind^}+{" directionText "}")
        return
    }

    if GetKeyState("Alt", "P") {
        SendInput("{Blind^}!{" directionText "}")
        return
    }

    if lWinHeld || rWinHeld {
        SendWinDirection(directionText)
        return
    }

    SendBareArrow(directionText)
}

ReleaseStuckWin()

; Win は通したまま、このスクリプトが押下を覚えておく。
; GetKeyState は、キーアップがマスクされたあと押しっぱなしのままになる。
~*LWin:: {
    global lWinHeld, needWinRelease
    lWinHeld := true
    needWinRelease := true
}

~*LWin up:: {
    global lWinHeld
    lWinHeld := false
}

~*RWin:: {
    global rWinHeld, needWinRelease
    rWinHeld := true
    needWinRelease := true
}

~*RWin up:: {
    global rWinHeld
    rWinHeld := false
}

; ----- 左 Ctrl をベースにした方向キー -----
; 左 Ctrl + I/K/J/L = Up/Down/Left/Right（修飾なし）
; 左 Ctrl + Shift + I/K/J/L = 拡張選択移動
; 左 Ctrl + Alt + I/K/J/L = Alt + 方向
; 左 Ctrl + Win + I/K/J/L = Win + 方向
LControl & i::SendDirectionalInput("Up")
LControl & k::SendDirectionalInput("Down")
LControl & j::SendDirectionalInput("Left")
LControl & l::SendDirectionalInput("Right")

; ----- 端末起動 -----
; 左 Ctrl + T = Windows Terminal を開く
LControl & t::Run("*RunAs C:\Users\gunjo\AppData\Local\Microsoft\WindowsApps\wt.exe")
