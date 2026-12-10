package com.sismics.util;

import org.junit.Test;

import javax.imageio.ImageIO;
import java.awt.Color;
import java.awt.Graphics2D;
import java.awt.image.BufferedImage;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

/**
 * 实验七补充的单元测试：覆盖 ImageUtil 中原本未被覆盖的纯函数分支。
 *
 * <p>原覆盖率 33.3%（16/48 行），主要缺口在 {@code writeJpeg} 的 alpha 剥离分支、
 * {@code computeGravatar} 的归一化与空值分支、{@code isBlack} 的两种像素类型分支。
 */
public class ImageUtilExtraTest {

    @Test
    public void computeGravatarNormalizesInput() {
        // 官方算法：email 去空格 + 转小写 + UTF-8 + MD5
        assertEquals("55502f40dc8b7c769880b10874abc9d0", ImageUtil.computeGravatar("test@example.com"));
        // 大小写与首尾空格必须归一化成同一个哈希
        assertEquals("55502f40dc8b7c769880b10874abc9d0", ImageUtil.computeGravatar("  TEST@Example.COM  "));
        assertEquals("4c27c6ea1b68dcd3caa185d28bae1a01", ImageUtil.computeGravatar("  zjyyy11@example.com  "));
        assertNull(ImageUtil.computeGravatar(null));
    }

    @Test
    public void writeJpegProducesReadableImage() throws Exception {
        BufferedImage image = new BufferedImage(16, 12, BufferedImage.TYPE_INT_RGB);
        Graphics2D graphics = image.createGraphics();
        graphics.setColor(new Color(10, 120, 200));
        graphics.fillRect(0, 0, 16, 12);
        graphics.dispose();

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        ImageUtil.writeJpeg(image, out);

        byte[] bytes = out.toByteArray();
        assertTrue("JPEG 输出应当非空", bytes.length > 100);
        assertEquals("JPEG 魔数 SOI 首字节", (byte) 0xFF, bytes[0]);
        assertEquals("JPEG 魔数 SOI 次字节", (byte) 0xD8, bytes[1]);

        BufferedImage back = ImageIO.read(new ByteArrayInputStream(bytes));
        assertNotNull("写出的字节应当能被读回", back);
        assertEquals(16, back.getWidth());
        assertEquals(12, back.getHeight());
    }

    @Test
    public void writeJpegStripsAlphaChannel() throws Exception {
        // TYPE_INT_ARGB 触发 writeJpeg 里的 alpha 剥离分支，输出仍是 RGB JPEG
        BufferedImage image = new BufferedImage(8, 8, BufferedImage.TYPE_INT_ARGB);
        image.setRGB(0, 0, 0x00000000);

        ByteArrayOutputStream out = new ByteArrayOutputStream();
        ImageUtil.writeJpeg(image, out);

        BufferedImage back = ImageIO.read(new ByteArrayInputStream(out.toByteArray()));
        assertNotNull(back);
        assertEquals(8, back.getWidth());
        assertFalse("JPEG 不支持 alpha，读回不应再带透明通道", back.getColorModel().hasAlpha());
    }

    @Test
    public void isBlackOnRgbImage() {
        BufferedImage black = new BufferedImage(2, 2, BufferedImage.TYPE_INT_RGB);
        black.setRGB(0, 0, 0x000000);
        assertTrue(ImageUtil.isBlack(black, 0, 0));

        BufferedImage white = new BufferedImage(2, 2, BufferedImage.TYPE_INT_RGB);
        white.setRGB(0, 0, 0xFFFFFF);
        assertFalse(ImageUtil.isBlack(white, 0, 0));

        // 灰度中间值：140 是代码里的亮度阈值，128 应当判黑
        BufferedImage gray = new BufferedImage(2, 2, BufferedImage.TYPE_INT_RGB);
        gray.setRGB(0, 0, 0x808080);
        assertTrue(ImageUtil.isBlack(gray, 0, 0));
    }

    @Test
    public void isBlackOnBinaryImage() {
        // TYPE_BYTE_BINARY 走 raster 取样分支，0 = 黑，1 = 白
        BufferedImage image = new BufferedImage(2, 2, BufferedImage.TYPE_BYTE_BINARY);
        assertTrue(ImageUtil.isBlack(image, 0, 0));

        image.getRaster().setSample(1, 1, 0, 1);
        assertFalse(ImageUtil.isBlack(image, 1, 1));
    }
}
