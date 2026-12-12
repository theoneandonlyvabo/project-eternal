package gui;

import battle.BattleManager;
import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.RenderingHints;
import java.awt.image.BufferedImage;

/** Replaceable, code-drawn pixel art. No external battle assets required. */
final class BattleArt {
    private final BufferedImage arena = new BufferedImage(384, 216, BufferedImage.TYPE_INT_RGB);
    private final BufferedImage traveler;
    private final BufferedImage enemy;

    BattleArt() {
        traveler = sprite(new String[] {
            "      11111     ",
            "     122221     ",
            "    12222221    ",
            "    12333221    ",
            "    1336331     ",
            "     133331     ",
            "    144441      ",
            "   14444441     ",
            "  144554441     ",
            " 14555554431    ",
            " 145555543331   ",
            " 14455554131    ",
            " 144555541  77  ",
            " 144455541  77  ",
            " 144455541  77  ",
            " 144455541  77  ",
            " 144455541  77  ",
            "  11111111  88  ",
            "   199991   88  ",
            "   199991       ",
            "   191191       ",
            "   191191       ",
            "  19911991      ",
            "  11111111      "
        }, new int[] {0, 0x171c22, 0x40434c, 0xc2a183, 0x335653, 0x4d7770,
                0x171c22, 0xbfc6b2, 0x9e7846, 0x48434a});
        enemy = sprite(new String[] {
            "       1        1       ",
            "       21      12       ",
            "       221111122        ",
            "        233332         ",
            "        233332         ",
            "       23333332        ",
            "       23363332        ",
            "        233332         ",
            "        144441         ",
            "      114444411        ",
            "     15514441551       ",
            "    1555144155551      ",
            "   155551441555551     ",
            "   155551771555551     ",
            "  15555177771555531    ",
            "  15551777777155331    ",
            "  1555177777715511  8  ",
            "  155517777771551   88 ",
            "  155517777771551  888 ",
            "  155517777771551   9  ",
            "  155517777771551   9  ",
            " 15555177777715551  9  ",
            " 15555177777715551  9  ",
            " 15555177777715551  9  ",
            " 15555111111115551  9  ",
            " 155551 11 11 5551  9  ",
            " 15551  11 11  551  9  ",
            " 1551   11 11   51  9  ",
            " 151    11 11    1  9  ",
            " 11    111 111      9  ",
            "      1221 1221     9  ",
            "      1111 1111     9  "
        }, new int[] {0, 0x201a24, 0x713b32, 0xc89b77, 0xaa683f, 0x6f3036,
                0xffd887, 0x493a46, 0xeac889, 0x997553});
        paintArena();
    }

    private void paintArena() {
        Graphics2D g = arena.createGraphics();
        rect(g, 0x14171c, 0, 0, 384, 216);
        rect(g, 0x252831, 0, 34, 384, 99);
        for (int row = 0; row < 7; row++) {
            for (int col = 0; col < 13; col++) {
                int x = col * 34 - (row % 2) * 17;
                int y = 35 + row * 14;
                rect(g, (row + col) % 3 == 0 ? 0x30303a : 0x2a2c35, x, y, 32, 12);
                rect(g, 0x363640, x + 1, y, 30, 1);
            }
        }
        for (int x : new int[] {40, 168, 296}) {
            rect(g, 0x10151d, x, 43, 46, 70);
            rect(g, 0x42404a, x - 3, 47, 3, 71);
            rect(g, 0x42404a, x + 46, 47, 3, 71);
            rect(g, 0x42404a, x + 4, 39, 38, 4);
            rect(g, 0x42404a, x, 43, 46, 4);
            rect(g, 0x232732, x + 8, 55, 30, 48);
            rect(g, 0x40404c, x + 22, 47, 2, 62);
            rect(g, 0x40404c, x + 8, 75, 30, 2);
        }
        for (int x : new int[] {16, 112, 256, 360}) {
            rect(g, 0x48454b, x, 35, 10, 94);
            rect(g, 0x35343f, x + 7, 35, 5, 94);
            rect(g, 0x5b5153, x - 3, 35, 18, 5);
            rect(g, 0x5b5153, x - 4, 123, 20, 7);
        }
        rect(g, 0x514348, 0, 127, 384, 3);
        rect(g, 0x292730, 0, 130, 384, 86);
        for (int row = 0; row < 6; row++) {
            for (int col = 0; col < 10; col++) {
                int x = col * 44 - (row % 2) * 22;
                int y = 132 + row * 16;
                rect(g, (row + col) % 2 == 0 ? 0x363139 : 0x302d35, x, y, 42, 14);
                rect(g, 0x463b42, x + 1, y, 40, 1);
            }
        }
        for (int x : new int[] {136, 236}) {
            rect(g, 0x161923, x - 3, 86, 10, 22);
            rect(g, 0x97724c, x, 85, 4, 15);
            rect(g, 0xb6643b, x - 2, 80, 8, 9);
            rect(g, 0xe6a65c, x, 76, 4, 10);
            rect(g, 0xf5d897, x + 1, 79, 2, 7);
        }
        g.dispose();
    }

    void draw(Graphics2D g, BattleManager battle, int tick) {
        g.setRenderingHint(RenderingHints.KEY_INTERPOLATION,
                RenderingHints.VALUE_INTERPOLATION_NEAREST_NEIGHBOR);
        g.drawImage(arena, 0, 0, 1536, 864, null);
        boolean reacting = battle.isRecovering() && !battle.isFinished();
        boolean attacking = reacting && "HIT".equals(battle.lastOutcome);
        boolean deflecting = reacting && "PERFECT".equals(battle.lastOutcome);
        int idle = battle.isFinished() ? 0 : (tick / 30 % 2) * 4;
        int heroX = 320 + (attacking ? 40 : 0);
        int enemyX = 1032 - (reacting && !attacking ? 32 : 0);
        rect(g, 0x171820, 296, 504, 208, 16);
        rect(g, 0x171820, 1016, 504, 240, 16);
        if (battle.phase != BattleManager.Phase.PLAYER_DEAD) {
            g.drawImage(traveler, heroX, 320 + idle, 128, 192, null);
        } else {
            rect(g, 0x335653, 332, 492, 112, 16);
        }
        if (battle.phase != BattleManager.Phase.ENEMY_DEAD) {
            g.drawImage(enemy, enemyX, 256 + idle, 192, 256, null);
        }
        if (attacking) spark(g, 1100, 356, 0xffd78c);
        if (deflecting) spark(g, 464, 388, 0xa4d7bf);
        if (reacting && !attacking && !deflecting) {
            spark(g, 388, 388, 0xcd795f);
        }
    }

    private void spark(Graphics2D g, int x, int y, int color) {
        rect(g, color, x - 4, y - 28, 8, 56);
        rect(g, color, x - 24, y - 4, 48, 8);
        rect(g, color, x - 16, y - 16, 32, 32);
        rect(g, 0xffecd1, x - 4, y - 4, 8, 8);
    }

    private static BufferedImage sprite(String[] pixels, int[] palette) {
        int width = 0;
        for (String row : pixels) width = Math.max(width, row.length());
        BufferedImage image = new BufferedImage(width, pixels.length, BufferedImage.TYPE_INT_ARGB);
        for (int y = 0; y < pixels.length; y++) {
            for (int x = 0; x < pixels[y].length(); x++) {
                char pixel = pixels[y].charAt(x);
                if (pixel != ' ') image.setRGB(x, y, 0xff000000 | palette[pixel - '0']);
            }
        }
        return image;
    }

    private static void rect(Graphics2D g, int rgb, int x, int y, int w, int h) {
        g.setColor(new Color(rgb));
        g.fillRect(x, y, w, h);
    }
}
