package gui;

import battle.BattleAction;
import battle.BattleManager;
import battle.BattleMove;
import java.awt.Color;
import java.awt.Font;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.event.KeyEvent;
import java.io.InputStream;
import main.GamePanel;

public final class UI_Battle {
    private static final Color BG = new Color(0x13171c);
    private static final Color BORDER = new Color(0x635b50);
    private static final Color TEXT = new Color(0xe3ddd1);
    private static final Color MUTED = new Color(0xa6a094);
    private static final Color TEAL = new Color(0x81b5a2);
    private static final Color GOLD = new Color(0xe7bc79);
    private static final Color RED = new Color(0xd08776);
    private static final BattleAction[] ACTIONS = BattleAction.values();

    private final GamePanel gp;
    private final BattleArt art = new BattleArt();
    private Font font = new Font("Monospaced", Font.PLAIN, 28);
    private int selected;
    private int tick;

    public UI_Battle(GamePanel gp) {
        this.gp = gp;
        try (InputStream stream = getClass().getResourceAsStream("/fonts/determination.ttf")) {
            if (stream != null) font = Font.createFont(Font.TRUETYPE_FONT, stream).deriveFont(28f);
        } catch (Exception ignored) {
            // The standard font keeps the prototype usable without bundled fonts.
        }
    }

    public void reset() { selected = 0; tick = 0; }
    public void update() { tick = (tick + 1) % 3600; }

    /** Called on the game thread, never directly from AWT's event thread. */
    public void onKeyPressed(int key) {
        BattleManager b = gp.battleManager;
        boolean confirm = key == KeyEvent.VK_E || key == KeyEvent.VK_ENTER;
        if (b.isFinished()) {
            if (confirm) b.returnToWorld();
            else if (key == KeyEvent.VK_R) b.retryBattle();
            return;
        }
        if (b.phase == BattleManager.Phase.DEFENSE) {
            if (key == KeyEvent.VK_SPACE) b.tryDeflect();
            return;
        }
        switch (key) {
            case KeyEvent.VK_A, KeyEvent.VK_W, KeyEvent.VK_LEFT, KeyEvent.VK_UP ->
                    selected = Math.max(0, selected - 1);
            case KeyEvent.VK_D, KeyEvent.VK_S, KeyEvent.VK_RIGHT, KeyEvent.VK_DOWN ->
                    selected = Math.min(ACTIONS.length, selected + 1);
            case KeyEvent.VK_X -> b.endOffensePhase();
            default -> {
                if (confirm) {
                    if (selected == ACTIONS.length) b.endOffensePhase();
                    else b.tryAttack(ACTIONS[selected]);
                }
            }
        }
    }

    public void draw(Graphics2D graphics) {
        int width = gp.getWidth() > 0 ? gp.getWidth() : gp.screenWidth;
        int height = gp.getHeight() > 0 ? gp.getHeight() : gp.screenHeight;
        Graphics2D g = (Graphics2D) graphics.create();
        g.setColor(Color.BLACK);
        g.fillRect(0, 0, width, height);
        double scale = Math.min(width / 1536.0, height / 864.0);
        g.translate((width - 1536 * scale) / 2, (height - 864 * scale) / 2);
        g.scale(scale, scale);
        g.setRenderingHint(RenderingHints.KEY_ANTIALIASING, RenderingHints.VALUE_ANTIALIAS_OFF);
        g.setRenderingHint(RenderingHints.KEY_TEXT_ANTIALIASING, RenderingHints.VALUE_TEXT_ANTIALIAS_OFF);

        BattleManager b = gp.battleManager;
        art.draw(g, b, tick);
        drawHeader(g, b);
        panel(g, 40, 552, 1456, 272);
        text(g, b.phase == BattleManager.Phase.DEFENSE ? "DEFENSE / KEEP YOUR TIMING"
                : b.isFinished() ? "ENCOUNTER COMPLETE" : "OFFENSE / CHOOSE YOUR ACTION",
                64, 594, 26, TEXT);
        drawAP(g, b);
        if (b.isFinished()) drawResult(g, b);
        else if (b.phase == BattleManager.Phase.DEFENSE) drawDefense(g, b);
        else drawOffense(g, b);
        text(g, b.battleLog, 64, 773, 24, MUTED);
        String hint = b.isFinished() ? "[E] Return to world"
                : b.phase == BattleManager.Phase.DEFENSE
                ? "[SPACE] Deflect once per strike / 1 AP    |    No input = full damage"
                : "[A/D] Select    [E] Confirm    [X] End offense    |    Unspent AP carries into defense";
        text(g, hint, 64, 807, 23, TEXT);
        if (!b.feedbackMsg.isEmpty() && !b.isFinished()) {
            centered(g, b.feedbackMsg, 224, 28, GOLD);
        }
        if (!gp.isBattleFocused()) {
            panel(g, 440, 272, 656, 144);
            centered(g, "BATTLE PAUSED", 330, 36, GOLD);
            centered(g, "Focus the game window to continue.", 377, 26, TEXT);
        }
        g.dispose();
    }

    private void drawHeader(Graphics2D g, BattleManager b) {
        panel(g, 40, 32, 448, 116);
        text(g, "TRAVELER", 64, 70, 28, TEXT);
        health(g, 64, 92, 400, gp.player.currentHp, gp.player.getTotalMaxHp(), TEAL);
        panel(g, 968, 32, 528, 116);
        text(g, b.enemy.name, 992, 70, 28, TEXT);
        health(g, 992, 92, 480, b.enemyHP, b.enemy.maxHP, RED);
        centered(g, "ROUND " + String.format("%02d", b.roundNumber), 65, 28, GOLD);
        String phase = b.isFinished() ? "BATTLE ENDED"
                : b.phase == BattleManager.Phase.OFFENSE ? "YOUR TURN" : "ENEMY TURN";
        centered(g, phase, 105, 36, TEXT);
        centered(g, "WITHERFELD / COMBAT PROTOTYPE", 177, 20, MUTED);
    }

    private void drawAP(Graphics2D g, BattleManager b) {
        text(g, "AP " + b.currentAP + "/" + BattleManager.MAX_AP, 1080, 594, 26, GOLD);
        for (int i = 0; i < BattleManager.MAX_AP; i++) {
            g.setColor(i < b.currentAP ? GOLD : BORDER);
            g.drawRect(1200 + i * 44, 570, 32, 24);
            if (i < b.currentAP) g.fillRect(1204 + i * 44, 574, 25, 17);
        }
    }

    private void drawOffense(Graphics2D g, BattleManager b) {
        for (int i = 0; i <= ACTIONS.length; i++) {
            int x = 64 + i * 472;
            boolean end = i == ACTIONS.length;
            boolean unlocked = end || b.isActionUnlocked(ACTIONS[i]);
            boolean affordable = end || ACTIONS[i].canAfford(b.currentAP);
            g.setColor(selected == i ? TEAL : BORDER);
            g.fillRect(x, 620, 456, 108);
            g.setColor(BG);
            g.fillRect(x + 4, 624, 448, 100);
            Color label = unlocked && affordable ? TEXT : MUTED;
            text(g, (selected == i ? "> " : "  ") + (end ? "End offense" : ACTIONS[i].label),
                    x + 16, 658, 30, label);
            String detail = end ? "Keep " + b.currentAP + " AP for defense"
                    : !unlocked ? "Locked / requires " + ACTIONS[i].requiredArmament
                    : ACTIONS[i].apCost + " AP / " + b.getActionDamage(ACTIONS[i]) + " damage"
                    + (affordable ? "" : " / not enough AP");
            text(g, detail, x + 20, 698, 23, affordable ? MUTED : RED);
        }
    }

    private void drawDefense(Graphics2D g, BattleManager b) {
        if (b.isRecovering()) {
            centered(g, b.lastOutcome, 664, 38, "PERFECT".equals(b.lastOutcome) ? TEAL : RED);
            centered(g, "Next strike incoming...", 709, 24, MUTED);
            return;
        }
        BattleMove move = b.peekNextMove();
        if (move == null) return;
        text(g, move.name + " / " + move.damage + " damage", 64, 638, 28, TEXT);
        text(g, b.strikesRemaining + " strikes left", 1228, 638, 24, MUTED);
        int x = 64, y = 660, w = 1408;
        g.setColor(BORDER);
        g.fillRect(x, y, w, 32);
        g.setColor(new Color(0x333d40));
        g.fillRect(x + 4, y + 4, w - 8, 24);
        int start = x + (int) (w * BattleManager.PERFECT_START);
        int end = x + (int) (w * BattleManager.PERFECT_END);
        g.setColor(TEAL);
        g.fillRect(start, y + 4, end - start, 24);
        g.setColor(TEXT);
        g.fillRect(x + (int) ((w - 8) * b.getStrikeProgress()), y - 8, 8, 48);
        text(g, "EARLY / half damage", x, 728, 22, MUTED);
        text(g, "PERFECT / no damage", start, 728, 22, TEAL);
        if (b.currentAP == 0) {
            text(g, "0 AP: cannot deflect", 512, 728, 24, RED);
        } else {
            text(g, "[SPACE] / 1 AP", 592, 728, 24, GOLD);
        }
    }

    private void drawResult(Graphics2D g, BattleManager b) {
        boolean won = b.phase == BattleManager.Phase.ENEMY_DEAD;
        panel(g, 440, 248, 656, 240);
        centered(g, won ? "VICTORY" : "DEFEAT", 316, 52, won ? TEAL : RED);
        centered(g, won ? b.enemy.name + " defeated." : "Your journey is not over.", 363, 26, TEXT);
        centered(g, won ? "[E] Return to world" : "[R] Retry    [E] Return to world", 415, 28, GOLD);
        centered(g, "Prototype / no rewards or death penalties", 458, 21, MUTED);
        text(g, won ? "You survived " + b.roundNumber + " round(s)."
                : "Retry or return restores health for testing.", 64, 655, 30, TEXT);
        text(g, "Equipment, experience and world position are preserved.", 64, 702, 26, MUTED);
    }

    private void health(Graphics2D g, int x, int y, int width, int hp, int maxHP, Color color) {
        g.setColor(BORDER);
        g.fillRect(x, y, width, 12);
        g.setColor(color);
        g.fillRect(x, y, (int) (width * Math.max(0, Math.min(1, hp / (float) Math.max(1, maxHP)))), 12);
        text(g, hp + " / " + maxHP + " HP", x, y + 34, 22, TEXT);
    }

    private void panel(Graphics2D g, int x, int y, int w, int h) {
        g.setColor(BORDER);
        g.fillRect(x, y, w, h);
        g.setColor(BG);
        g.fillRect(x + 4, y + 4, w - 8, h - 8);
    }

    private void text(Graphics2D g, String text, int x, int y, int size, Color color) {
        g.setFont(font.deriveFont((float) size));
        g.setColor(color);
        g.drawString(text, x, y);
    }

    private void centered(Graphics2D g, String text, int y, int size, Color color) {
        g.setFont(font.deriveFont((float) size));
        text(g, text, (1536 - g.getFontMetrics().stringWidth(text)) / 2, y, size, color);
    }
}
