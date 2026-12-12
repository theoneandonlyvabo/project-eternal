package battle;

import java.awt.Graphics2D;
import java.awt.event.FocusEvent;
import java.awt.event.FocusListener;
import java.awt.event.KeyEvent;
import java.awt.event.KeyListener;
import java.awt.image.BufferedImage;
import java.io.File;
import java.util.List;
import javax.imageio.ImageIO;
import main.GamePanel;
import main.GameState;

public final class BattleInputTest {
    public static void main(String[] args) throws Exception {
        GamePanel gp = new GamePanel();
        KeyListener keyboard = gp.getKeyListeners()[0];
        gp.gameState = GameState.WORLD;
        press(gp, keyboard, KeyEvent.VK_W);
        gp.nav.onTab();
        gp.battleManager.startBattle(enemy(100, 1));
        check(!gp.nav.isOpen(), "Battle closes world menus");
        int worldY = gp.player.worldY;
        press(gp, keyboard, KeyEvent.VK_E);
        check(gp.battleManager.enemyHP == 100, "AWT queues input instead of mutating battle");
        gp.update();
        check(gp.battleManager.enemyHP == 98, "Queued attack applied on update");
        for (int i = 0; i < 20; i++) gp.update();
        press(gp, keyboard, KeyEvent.VK_E);
        gp.update();
        check(gp.battleManager.enemyHP == 98, "Held E cannot auto-repeat attacks");
        release(gp, keyboard, KeyEvent.VK_E);
        press(gp, keyboard, KeyEvent.VK_I);
        gp.update();
        check(!gp.nav.isOpen(), "Battle cannot open inventory");
        check(gp.player.worldY == worldY, "World movement is frozen");
        release(gp, keyboard, KeyEvent.VK_I);
        press(gp, keyboard, KeyEvent.VK_X);
        gp.update();
        check(gp.battleManager.phase == BattleManager.Phase.DEFENSE, "X ends offense");
        release(gp, keyboard, KeyEvent.VK_X);
        FocusListener focus = gp.getFocusListeners()[0];
        focus.focusLost(new FocusEvent(gp, FocusEvent.FOCUS_LOST));
        float pausedProgress = gp.battleManager.getStrikeProgress();
        for (int i = 0; i < 180; i++) gp.update();
        check(gp.battleManager.getStrikeProgress() == pausedProgress, "Lost focus freezes timing");
        check(gp.player.currentHp == 10, "No damage while unfocused");
        focus.focusGained(new FocusEvent(gp, FocusEvent.FOCUS_GAINED));
        for (int i = 0; i < 89; i++) gp.update();
        press(gp, keyboard, KeyEvent.VK_SPACE);
        gp.update();
        check("PERFECT".equals(gp.battleManager.lastOutcome), "SPACE uses visible timing");
        check(gp.player.currentHp == 10, "Perfect preserved HP");
        release(gp, keyboard, KeyEvent.VK_SPACE);

        gp.battleManager.startBattle(enemy(2, 1));
        press(gp, keyboard, KeyEvent.VK_E);
        gp.update();
        check(gp.battleManager.isFinished(), "Attack reaches result screen");
        press(gp, keyboard, KeyEvent.VK_E);
        gp.update();
        check(gp.gameState == GameState.BATTLE, "Held confirm does not dismiss result");
        release(gp, keyboard, KeyEvent.VK_E);
        press(gp, keyboard, KeyEvent.VK_E);
        gp.update();
        check(gp.gameState == GameState.WORLD, "Fresh E returns to world");
        press(gp, keyboard, KeyEvent.VK_E);
        check(!gp.dialogManager.isActive, "Held exit key must not start a world interaction");
        release(gp, keyboard, KeyEvent.VK_E);
        for (int i = 0; i < 65; i++) gp.update();
        check(gp.player.worldY == worldY, "Movement held before battle was cleared");

        // A held battle movement key must not leak its auto-repeat into exploration.
        gp.battleManager.startBattle(enemy(2, 1));
        press(gp, keyboard, KeyEvent.VK_W);
        press(gp, keyboard, KeyEvent.VK_E);
        gp.update();
        release(gp, keyboard, KeyEvent.VK_E);
        press(gp, keyboard, KeyEvent.VK_E);
        gp.update();
        press(gp, keyboard, KeyEvent.VK_W);
        gp.update();
        check(gp.player.worldY == worldY, "Held battle key must be released before world movement");
        release(gp, keyboard, KeyEvent.VK_W);
        release(gp, keyboard, KeyEvent.VK_E);

        // The real JSON dialog must still hand off to battle without a debug shortcut.
        gp.dialogManager.startDialog("npc_messmer");
        for (int i = 0; i < 5; i++) gp.dialogManager.advance();
        check(gp.gameState == GameState.BATTLE, "Messmer dialog enters battle");
        check(!gp.dialogManager.isActive, "Dialog ends before combat input");
        check(gp.dialogManager.hasSeen("initial_messmer"), "One-time dialog flag survives");

        if (args.length > 0) {
            render(gp, args[0] + "/offense.png", 1536, 864);
            gp.battleManager.endOffensePhase();
            for (int i = 0; i < 90; i++) gp.battleManager.update();
            render(gp, args[0] + "/defense.png", 1536, 864);
            render(gp, args[0] + "/defense-small.png", 1024, 768);
            gp.battleManager.tryDeflect();
            render(gp, args[0] + "/perfect.png", 1536, 864);
            gp.battleManager.startBattle(enemy(2, 1));
            gp.battleManager.tryAttack(BattleAction.PUNCH);
            render(gp, args[0] + "/victory.png", 1536, 864);
            gp.battleManager.startBattle(enemy(100, 10));
            gp.battleManager.endOffensePhase();
            gp.battleManager.skipStrike();
            render(gp, args[0] + "/defeat.png", 1536, 864);
        }
        System.out.println("PASS: battle keyboard, world isolation, dialog handoff and rendering");
    }

    private static EnemyData enemy(int hp, int damage) {
        return new EnemyData("Training opponent", hp, 1,
                List.of(new BattleMove("Strike", damage, 120)));
    }

    private static void press(GamePanel gp, KeyListener keyboard, int code) {
        keyboard.keyPressed(new KeyEvent(gp, KeyEvent.KEY_PRESSED, 0, 0, code, KeyEvent.CHAR_UNDEFINED));
    }

    private static void release(GamePanel gp, KeyListener keyboard, int code) {
        keyboard.keyReleased(new KeyEvent(gp, KeyEvent.KEY_RELEASED, 0, 0, code, KeyEvent.CHAR_UNDEFINED));
    }

    private static void render(GamePanel gp, String file, int width, int height) throws Exception {
        gp.setSize(width, height);
        BufferedImage image = new BufferedImage(width, height, BufferedImage.TYPE_INT_RGB);
        Graphics2D g = image.createGraphics();
        gp.battleUI.draw(g);
        g.dispose();
        ImageIO.write(image, "png", new File(file));
    }

    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }
}
