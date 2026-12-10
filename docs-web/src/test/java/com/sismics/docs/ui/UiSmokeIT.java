package com.sismics.docs.ui;

import org.junit.AfterClass;
import org.junit.BeforeClass;
import org.junit.Test;
import org.openqa.selenium.By;
import org.openqa.selenium.OutputType;
import org.openqa.selenium.TakesScreenshot;
import org.openqa.selenium.WebDriver;
import org.openqa.selenium.WebElement;
import org.openqa.selenium.chrome.ChromeDriver;
import org.openqa.selenium.chrome.ChromeOptions;
import org.openqa.selenium.support.ui.ExpectedConditions;
import org.openqa.selenium.support.ui.WebDriverWait;

import java.io.File;
import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.time.Duration;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertTrue;

/**
 * 实验七 UI 回归脚本：用 Selenium 驱动真实 Chrome 跑 Teedy 的登录主流程。
 *
 * <p>不接入默认的 mvn test（类名以 IT 结尾，surefire 默认不收集），
 * 需要先启动站点，再显式执行：
 * <pre>
 *   mvn -pl docs-web jetty:run -Djetty.http.port=8081
 *   mvn -pl docs-web surefire:test -Dtest=UiSmokeIT
 * </pre>
 * 站点地址可用 -Dteedy.base.url 覆盖，截图目录用 -Dteedy.shot.dir 覆盖。
 */
public class UiSmokeIT {

    private static final String BASE_URL = System.getProperty("teedy.base.url", "http://localhost:8081/docs-web/src/index.html");
    private static final Path SHOT_DIR = Paths.get(System.getProperty("teedy.shot.dir",
            "D:\\project\\softeng-lab\\实验07_单元测试与UI测试"));

    private static WebDriver driver;
    private static WebDriverWait wait;

    @BeforeClass
    public static void startBrowser() throws IOException {
        Files.createDirectories(SHOT_DIR);
        ChromeOptions options = new ChromeOptions();
        options.addArguments("--headless=new", "--disable-gpu", "--window-size=1440,900", "--lang=zh-CN");
        driver = new ChromeDriver(options);
        wait = new WebDriverWait(driver, Duration.ofSeconds(20));
    }

    @AfterClass
    public static void stopBrowser() {
        if (driver != null) {
            driver.quit();
        }
    }

    @Test
    public void loginPageRenders() {
        driver.get(BASE_URL);
        WebElement username = wait.until(ExpectedConditions.visibilityOfElementLocated(By.id("inputUsername")));
        assertTrue("用户名输入框应可见", username.isDisplayed());
        assertTrue("密码框应可见", driver.findElement(By.id("inputPassword")).isDisplayed());
        assertTrue("登录按钮应存在", driver.findElement(By.cssSelector("button[type=submit]")).isDisplayed());
        // 实验二加进登录页的学号，这里顺带做一次回归
        assertTrue("登录页应显示学号", driver.getPageSource().contains("242210709133"));
        screenshot("ui_01_登录页.png");
    }

    @Test
    public void loginWithAdminSucceeds() {
        login("admin", "admin");

        wait.until(ExpectedConditions.urlContains("/document"));
        assertTrue("登录后应进入文档页", driver.getCurrentUrl().contains("/document"));
        // 文档页应有“新建文档”入口
        wait.until(ExpectedConditions.presenceOfElementLocated(By.cssSelector("[ng-click*='openCreateDocument'], .btn-primary")));
        assertTrue("页面应渲染出 Teedy 主界面", driver.getPageSource().contains("ng-app"));
        dismissOnboarding();
        screenshot("ui_02_登录成功_文档页.png");
    }

    @Test
    public void loginWithWrongPasswordShowsDialog() {
        login("admin", "definitely-wrong-password");

        WebElement dialog = wait.until(ExpectedConditions.visibilityOfElementLocated(By.cssSelector(".modal-dialog")));
        assertTrue("错误口令应弹出提示框", dialog.isDisplayed());
        assertTrue("仍应停留在登录页", driver.getCurrentUrl().contains("login") || driver.getCurrentUrl().endsWith("/docs-web/"));
        screenshot("ui_03_错误口令提示.png");
    }

    private void dismissOnboarding() {
        // 首次登录会有 "First time?" 引导弹窗，截图前关掉，避免遮挡主界面
        try {
            WebElement close = wait.until(ExpectedConditions.elementToBeClickable(
                    By.cssSelector(".modal-dialog .close")));
            close.click();
            wait.until(ExpectedConditions.invisibilityOfElementLocated(By.cssSelector(".modal-dialog")));
        } catch (RuntimeException ignored) {
            // 没有引导弹窗时不影响测试
        }
    }

    private void login(String username, String password) {
        driver.get(BASE_URL);
        WebElement userInput = wait.until(ExpectedConditions.visibilityOfElementLocated(By.id("inputUsername")));
        userInput.clear();
        userInput.sendKeys(username);
        WebElement passwordInput = driver.findElement(By.id("inputPassword"));
        passwordInput.clear();
        passwordInput.sendKeys(password);
        driver.findElement(By.cssSelector("button[type=submit]")).click();
    }

    private void screenshot(String fileName) {
        try {
            File png = ((TakesScreenshot) driver).getScreenshotAs(OutputType.FILE);
            Files.copy(png.toPath(), SHOT_DIR.resolve(fileName),
                    java.nio.file.StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            throw new IllegalStateException("保存截图失败: " + fileName, e);
        }
    }
}
