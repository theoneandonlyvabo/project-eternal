package battle;

import item.Armament;
import java.util.ArrayList;
import java.util.List;
import java.util.Random;
import main.GamePanel;
import main.GameState;

public class BattleManager {

    // -------------------------------------------------------------------------
    // CONSTANTS
    // -------------------------------------------------------------------------
    public static final int MAX_AP       = 6;
    public static final int DEFLECT_COST = 1;
    public static final int ITEM_COST    = 1;
    public static final int FLEE_COST    = 0;
    // Prototype timing at 60 updates/second; tune after playtesting.
    public static final float PERFECT_START = 0.70f;
    public static final float PERFECT_END   = 0.85f;
    public static final int STRIKE_RECOVERY = 36;

    // -------------------------------------------------------------------------
    // STATE
    // -------------------------------------------------------------------------
    public enum Phase { OFFENSE, DEFENSE, ENEMY_DEAD, PLAYER_DEAD }

    private final GamePanel gp;
    private final Random    rng = new Random();

    public EnemyData enemy;
    public int       enemyHP;
    public int       currentAP;
    public Phase     phase;
    public int       strikesRemaining;
    public String    battleLog  = "";
    public String    feedbackMsg = "";
    public String    lastOutcome = "";
    public int       roundNumber = 1;

    private final List<BattleMove> roundMoves = new ArrayList<>();
    private int              moveIndex  = 0;
    private int strikeFrame = 0;
    private int recoveryFrames = 0;

    public BattleManager(GamePanel gp) {
        this.gp = gp;
    }

    // -------------------------------------------------------------------------
    // START
    // -------------------------------------------------------------------------
    public void startBattle(EnemyData enemyData) {
        if (enemyData == null || enemyData.maxHP <= 0 || enemyData.strikesPerRound <= 0
                || enemyData.movePool == null || enemyData.movePool.isEmpty()) {
            throw new IllegalArgumentException("Battle needs a living enemy with moves");
        }
        this.enemy       = enemyData;
        this.enemyHP     = enemyData.maxHP;
        this.currentAP   = MAX_AP;
        this.phase       = Phase.OFFENSE;
        this.battleLog   = "Your turn. Keep some AP for defense.";
        this.feedbackMsg = "";
        this.lastOutcome = "";
        this.roundNumber = 1;
        this.strikesRemaining = 0;
        roundMoves.clear();
        moveIndex = 0;
        strikeFrame = 0;
        recoveryFrames = 0;
        gp.enterBattle();
    }

    public void update() {
        if (gp.gameState != GameState.BATTLE || isFinished()) return;
        if (recoveryFrames > 0) {
            recoveryFrames--;
            if (recoveryFrames == 0) {
                strikeFrame = 0;
                lastOutcome = "";
                feedbackMsg = "";
            }
            return;
        }
        if (phase == Phase.DEFENSE) {
            BattleMove move = peekNextMove();
            if (move != null && ++strikeFrame >= Math.max(1, move.frameCount)) {
                skipStrike();
            }
        }
    }

    public float getStrikeProgress() {
        BattleMove move = peekNextMove();
        return move == null ? 0f : Math.min(1f, strikeFrame / (float) Math.max(1, move.frameCount));
    }

    public boolean isRecovering() { return recoveryFrames > 0; }

    public boolean isFinished() {
        return phase == Phase.ENEMY_DEAD || phase == Phase.PLAYER_DEAD;
    }

    public int getActionDamage(BattleAction action) {
        float multiplier = gp.player.accessory != null
                ? gp.player.accessory.damageMultiplier : 1.0f;
        return action.calcDamage(gp.player.baseDamage, multiplier);
    }

    public boolean isActionUnlocked(BattleAction action) {
        Armament.ArmamentType equipped = gp.player.mainHand != null
                ? gp.player.mainHand.armamentType : null;
        return action.isUnlocked(equipped);
    }

    // -------------------------------------------------------------------------
    // OFFENSE
    // -------------------------------------------------------------------------
    public boolean tryAttack(BattleAction action) {
        if (gp.gameState != GameState.BATTLE || phase != Phase.OFFENSE || isRecovering()) return false;

        if (!isActionUnlocked(action)) {
            feedbackMsg = action.label + " requires " + action.requiredArmament;
            return false;
        }
        if (!action.canAfford(currentAP)) {
            feedbackMsg = "AP not enough";
            return false;
        }

        currentAP -= action.apCost;
        feedbackMsg = "";

        int dmg = getActionDamage(action);
        enemyHP = Math.max(0, enemyHP - dmg);
        battleLog = "You used " + action.label + " — " + dmg + " damage.";
        lastOutcome = "HIT";
        recoveryFrames = 12;

        if (enemyHP <= 0) phase = Phase.ENEMY_DEAD;

        return true;
    }

    public void endOffensePhase() {
        if (gp.gameState != GameState.BATTLE || phase != Phase.OFFENSE) return;
        phase = Phase.DEFENSE;
        strikeFrame = 0;
        recoveryFrames = 0;
        lastOutcome = "";
        feedbackMsg = "";
        battleLog = "Enemy turn. Press SPACE in the marked window to deflect.";
        prepareRoundMoves();
    }

    // -------------------------------------------------------------------------
    // DEFENSE
    // -------------------------------------------------------------------------
    private void prepareRoundMoves() {
        roundMoves.clear();
        List<BattleMove> pool = new ArrayList<>(enemy.movePool);
        for (int i = 0; i < enemy.strikesPerRound; i++) {
            roundMoves.add(pool.get(rng.nextInt(pool.size())));
        }
        strikesRemaining = enemy.strikesPerRound;
        moveIndex        = 0;
    }

    public BattleMove peekNextMove() {
        if (phase != Phase.DEFENSE || moveIndex >= roundMoves.size()) return null;
        return roundMoves.get(moveIndex);
    }

    public boolean tryDeflect() {
        if (gp.gameState != GameState.BATTLE || phase != Phase.DEFENSE || isRecovering()) return false;
        if (currentAP < DEFLECT_COST) {
            feedbackMsg = "AP not enough";
            return false;
        }
        currentAP -= DEFLECT_COST;
        feedbackMsg = "";
        float progress = getStrikeProgress();
        String outcome = progress < PERFECT_START ? "EARLY"
                : progress <= PERFECT_END ? "PERFECT" : "LATE";
        resolveDeflect(outcome, peekNextMove());
        return true;
    }

    /** Resolve a timing attempt or timeout for the current strike, at most once. */
    public void resolveDeflect(String outcome, BattleMove move) {
        if (gp.gameState != GameState.BATTLE || phase != Phase.DEFENSE || isRecovering()
                || move == null || move != peekNextMove()) return;
        int dmgTaken = switch (outcome) {
            case "PERFECT" -> 0;
            case "EARLY"   -> move.damage / 2;
            default        -> move.damage;
        };
        applyDamageToPlayer(dmgTaken);
        lastOutcome = outcome;
        feedbackMsg = outcome + (dmgTaken == 0 ? " - no damage" : " - " + dmgTaken + " damage taken");
        battleLog = enemy.name + " used " + move.name +
                    (dmgTaken == 0 ? " — blocked." : " — " + dmgTaken + " damage.");
        advanceStrike();
    }

    public void skipStrike() {
        if (gp.gameState != GameState.BATTLE || phase != Phase.DEFENSE || isRecovering()) return;
        BattleMove move = peekNextMove();
        if (move == null) return;
        resolveDeflect("MISS", move);
    }

    public boolean tryUseItem() {
        feedbackMsg = "Items are not available in this combat prototype.";
        return false;
    }

    private void advanceStrike() {
        moveIndex++;
        strikesRemaining--;
        recoveryFrames = STRIKE_RECOVERY;
        if (phase == Phase.PLAYER_DEAD) return;
        if (strikesRemaining <= 0) endDefensePhase();
    }

    private void endDefensePhase() {
        currentAP = MAX_AP;
        phase     = Phase.OFFENSE;
        roundNumber++;
    }

    public void retryBattle() {
        if (gp.gameState != GameState.BATTLE || phase != Phase.PLAYER_DEAD) return;
        gp.player.currentHp = gp.player.getTotalMaxHp();
        startBattle(enemy);
    }

    public void returnToWorld() {
        if (gp.gameState != GameState.BATTLE || !isFinished()) return;
        // Prototype recovery only: checkpoint/death penalties are not designed yet.
        if (phase == Phase.PLAYER_DEAD) gp.player.currentHp = gp.player.getTotalMaxHp();
        gp.leaveBattle();
    }

    // -------------------------------------------------------------------------
    // DAMAGE
    // -------------------------------------------------------------------------
    private void applyDamageToPlayer(int dmg) {
        gp.player.currentHp = Math.max(0, gp.player.currentHp - dmg);
        if (gp.player.currentHp <= 0) phase = Phase.PLAYER_DEAD;
    }

}
