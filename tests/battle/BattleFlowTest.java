package battle;

import java.util.List;
import main.GamePanel;
import main.GameState;

/** Dependency-free regression tests. Run with res/ on the classpath. */
public final class BattleFlowTest {
    private static int passed;
    private static int failed;

    public static void main(String[] args) {
        test("offense spends the shared AP pool", () -> {
            GamePanel gp = battle(100, 3, 2);
            check(gp.gameState == GameState.BATTLE, "Must enter battle");
            check(gp.battleManager.tryAttack(BattleAction.PUNCH), "Punch should work");
            check(gp.battleManager.currentAP == 5, "Punch costs one AP");
            gp.battleManager.endOffensePhase();
            check(gp.battleManager.currentAP == 5, "Defense must keep leftover AP");
        });
        test("locked attacks cannot spend AP", () -> {
            GamePanel gp = battle(100, 3, 2);
            check(!gp.battleManager.tryAttack(BattleAction.SLASH), "Slash requires katana");
            check(gp.battleManager.currentAP == 6, "Rejected attack must not spend AP");
        });
        test("surviving the round restores AP", () -> {
            GamePanel gp = battle(100, 3, 1);
            gp.battleManager.tryAttack(BattleAction.PUNCH);
            gp.battleManager.endOffensePhase();
            for (int i = 0; i < 3; i++) {
                gp.battleManager.skipStrike();
                ticks(gp, 36);
            }
            check(gp.battleManager.phase == BattleManager.Phase.OFFENSE, "Next offense");
            check(gp.battleManager.currentAP == 6, "New round restores all AP");
            check(gp.player.currentHp == 7, "All three strikes deal damage");
        });
        test("death on the last strike remains terminal", () -> {
            GamePanel gp = battle(100, 1, 10);
            gp.battleManager.endOffensePhase();
            gp.battleManager.skipStrike();
            check(gp.player.currentHp == 0, "Lethal damage clamps HP to zero");
            check(gp.battleManager.phase == BattleManager.Phase.PLAYER_DEAD,
                    "New round must not overwrite death");
        });
        test("deflect resolution outside defense is ignored", () -> {
            GamePanel gp = battle(100, 1, 4);
            gp.battleManager.resolveDeflect("MISS", new BattleMove("Invalid", 4, 120));
            check(gp.player.currentHp == 10, "Offense must not receive defense damage");
        });
        test("victory cannot accept further attacks", () -> {
            GamePanel gp = battle(2, 1, 2);
            gp.battleManager.tryAttack(BattleAction.PUNCH);
            check(gp.battleManager.phase == BattleManager.Phase.ENEMY_DEAD, "Victory");
            check(!gp.battleManager.tryAttack(BattleAction.PUNCH), "No post-victory attacks");
        });
        test("perfect timing spends AP and blocks damage", () -> {
            GamePanel gp = battle(100, 3, 4);
            gp.battleManager.endOffensePhase();
            ticks(gp, 90);
            check(gp.battleManager.tryDeflect(), "Deflect inside timing window");
            check(gp.battleManager.currentAP == 5, "One AP per attempt");
            check(gp.player.currentHp == 10, "Perfect blocks all damage");
            check("PERFECT".equals(gp.battleManager.lastOutcome), "Perfect feedback");
            check(!gp.battleManager.tryDeflect(), "Cannot repeat during recovery");
        });
        test("early timing gives half damage and cannot be rerolled", () -> {
            GamePanel gp = battle(100, 3, 4);
            gp.battleManager.endOffensePhase();
            check(gp.battleManager.tryDeflect(), "Early attempt is still an attempt");
            check(gp.player.currentHp == 8, "Early takes half damage");
            check(!gp.battleManager.tryDeflect(), "No second attempt on same strike");
            check(gp.battleManager.currentAP == 5, "Rejected repeat costs nothing");
        });
        test("late timing takes full damage", () -> {
            GamePanel gp = battle(100, 3, 4);
            gp.battleManager.endOffensePhase();
            ticks(gp, 115);
            gp.battleManager.tryDeflect();
            check(gp.player.currentHp == 6, "Late takes full damage");
            check("LATE".equals(gp.battleManager.lastOutcome), "Late feedback");
        });
        for (int frame : new int[] {83, 84, 102, 103}) {
            test("deflect window boundary at frame " + frame, () -> {
                GamePanel gp = battle(100, 3, 4);
                gp.battleManager.endOffensePhase();
                ticks(gp, frame);
                gp.battleManager.tryDeflect();
                String expected = frame < 84 ? "EARLY" : frame <= 102 ? "PERFECT" : "LATE";
                check(expected.equals(gp.battleManager.lastOutcome), "Boundary must be " + expected);
            });
        }
        test("unanswered strikes resolve automatically", () -> {
            GamePanel gp = battle(100, 3, 1);
            gp.battleManager.endOffensePhase();
            ticks(gp, 120);
            check(gp.player.currentHp == 9, "Timer expiry causes damage");
            check(gp.battleManager.strikesRemaining == 2, "Exactly one strike resolved");
            ticks(gp, 36);
            check(gp.player.currentHp == 9, "Recovery cannot apply duplicate damage");
            ticks(gp, 120 + 36 + 120);
            check(gp.battleManager.phase == BattleManager.Phase.OFFENSE, "Round completed");
            check(gp.battleManager.roundNumber == 2, "Round counter advances");
        });
        test("zero AP still progresses defense", () -> {
            GamePanel gp = battle(100, 1, 1);
            for (int i = 0; i < 6; i++) {
                gp.battleManager.tryAttack(BattleAction.PUNCH);
                ticks(gp, 36);
            }
            check(gp.battleManager.currentAP == 0, "Spent full AP pool");
            check(!gp.battleManager.tryAttack(BattleAction.PUNCH), "Cannot overspend AP");
            gp.battleManager.endOffensePhase();
            check(!gp.battleManager.tryDeflect(), "Cannot deflect without AP");
            ticks(gp, 120);
            check(gp.player.currentHp == 9, "Enemy still attacks");
            check(gp.battleManager.currentAP == 6, "AP restored after defense");
        });
        test("defeat can retry or return without resetting progression", () -> {
            GamePanel gp = battle(100, 1, 10);
            gp.player.exp = 25;
            gp.player.witherShards = 42;
            int x = gp.player.worldX;
            gp.battleManager.endOffensePhase();
            ticks(gp, 120);
            gp.battleManager.retryBattle();
            check(gp.player.currentHp == gp.player.getTotalMaxHp(), "Retry restores HP");
            check(gp.battleManager.roundNumber == 1, "Retry resets round");
            check(gp.battleManager.currentAP == 6, "Retry resets AP");
            check(gp.battleManager.phase == BattleManager.Phase.OFFENSE, "Retry offense");
            gp.battleManager.endOffensePhase();
            ticks(gp, 120);
            gp.battleManager.returnToWorld();
            check(gp.gameState == GameState.WORLD, "Return to exploration");
            check(gp.player.currentHp > 0, "Prototype defeat return restores HP");
            check(gp.player.exp == 25 && gp.player.witherShards == 42, "Keep progression");
            check(gp.player.worldX == x, "Keep world position");
        });
        test("active battle cannot exit or retry", () -> {
            GamePanel gp = battle(100, 1, 1);
            gp.battleManager.tryAttack(BattleAction.PUNCH);
            gp.battleManager.returnToWorld();
            gp.battleManager.retryBattle();
            check(gp.gameState == GameState.BATTLE, "Only terminal states may exit");
            check(gp.battleManager.enemyHP == 98, "Retry cannot reset active enemy");
        });
        test("victory returns with remaining HP and no invented rewards", () -> {
            GamePanel gp = battle(2, 1, 2);
            gp.player.currentHp = 7;
            gp.battleManager.tryAttack(BattleAction.PUNCH);
            gp.battleManager.returnToWorld();
            check(gp.gameState == GameState.WORLD, "Victory returns to world");
            check(gp.player.currentHp == 7, "Victory does not heal");
            check(gp.player.exp == 0 && gp.player.witherShards == 0, "No prototype rewards");
        });
        test("death before the last strike freezes further damage", () -> {
            GamePanel gp = battle(100, 3, 10);
            gp.battleManager.endOffensePhase();
            ticks(gp, 120);
            ticks(gp, 500);
            check(gp.battleManager.phase == BattleManager.Phase.PLAYER_DEAD, "Death stays terminal");
            check(gp.battleManager.strikesRemaining == 2, "Remaining strikes never execute");
            check(!gp.battleManager.tryDeflect(), "Deflect is disabled after death");
        });
        test("unimplemented items do not consume AP", () -> {
            GamePanel gp = battle(100, 3, 1);
            gp.battleManager.endOffensePhase();
            check(!gp.battleManager.tryUseItem(), "Items are not enabled in prototype");
            check(gp.battleManager.currentAP == 6, "No AP spent for unavailable actions");
        });
        System.out.println("Battle tests: " + passed + " passed, " + failed + " failed");
        if (failed > 0) throw new AssertionError("Battle regression suite failed");
    }

    private static GamePanel battle(int enemyHP, int strikes, int damage) {
        GamePanel gp = new GamePanel();
        gp.battleManager.startBattle(new EnemyData("Training opponent", enemyHP, strikes,
                List.of(new BattleMove("Strike", damage, 120))));
        return gp;
    }

    private static void test(String name, Runnable body) {
        try {
            body.run();
            passed++;
            System.out.println("PASS: " + name);
        } catch (AssertionError error) {
            failed++;
            System.err.println("FAIL: " + name + " - " + error.getMessage());
        }
    }

    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }

    private static void ticks(GamePanel gp, int count) {
        for (int i = 0; i < count; i++) gp.battleManager.update();
    }
}
