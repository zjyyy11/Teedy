package com.sismics.util.totp;

import org.junit.Test;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertNotNull;
import static org.junit.Assert.assertTrue;
import static org.junit.Assert.fail;

/**
 * 实验七补充的单元测试：覆盖 ReseedingSecureRandom 的构造分支与异常路径。
 *
 * <p>该类负责 TOTP 随机字节的生成，原覆盖率 39%（25 行未覆盖），
 * 缺口集中在三个构造器的参数校验、非法算法/提供者两条异常分支。
 */
public class ReseedingSecureRandomTest {

    @Test
    public void nextBytesFillsWholeBuffer() {
        ReseedingSecureRandom random = new ReseedingSecureRandom();
        byte[] bytes = new byte[64];
        random.nextBytes(bytes);

        assertEquals(64, bytes.length);
        boolean nonZero = false;
        for (byte b : bytes) {
            if (b != 0) {
                nonZero = true;
                break;
            }
        }
        assertTrue("随机字节不应整块为 0", nonZero);
    }

    @Test
    public void nextBytesIsRepeatable() {
        ReseedingSecureRandom random = new ReseedingSecureRandom("SHA1PRNG");

        byte[] first = new byte[16];
        byte[] second = new byte[16];
        random.nextBytes(first);
        random.nextBytes(second);

        // 两次输出应不同（同一实例在计数未达阈值时不重播种）
        boolean same = true;
        for (int i = 0; i < first.length; i++) {
            if (first[i] != second[i]) {
                same = false;
                break;
            }
        }
        assertTrue("连续两次取样不应相同", !same);
    }

    @Test
    public void rejectsNullAlgorithm() {
        try {
            new ReseedingSecureRandom((String) null);
            fail("算法为 null 时应抛 IllegalArgumentException");
        } catch (IllegalArgumentException e) {
            assertNotNull(e.getMessage());
        }
    }

    @Test
    public void rejectsNullProvider() {
        try {
            new ReseedingSecureRandom("SHA1PRNG", null);
            fail("提供者为 null 时应抛 IllegalArgumentException");
        } catch (IllegalArgumentException e) {
            assertNotNull(e.getMessage());
        }
    }

    @Test
    public void wrapsUnknownAlgorithm() {
        try {
            new ReseedingSecureRandom("NOT_A_REAL_ALGORITHM");
            fail("非法算法应包成 GoogleAuthenticatorException");
        } catch (GoogleAuthenticatorException e) {
            assertTrue(e.getMessage().contains("NOT_A_REAL_ALGORITHM"));
        }
    }

    @Test
    public void wrapsUnknownProvider() {
        try {
            new ReseedingSecureRandom("SHA1PRNG", "NOT_A_REAL_PROVIDER");
            fail("非法提供者应包成 GoogleAuthenticatorException");
        } catch (GoogleAuthenticatorException e) {
            assertTrue(e.getMessage().contains("NOT_A_REAL_PROVIDER"));
        }
    }
}
