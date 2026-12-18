import { test, expect } from "@playwright/test";
for (const mobile of [false, true])
  test(mobile ? "Mobile" : "Desktop", async ({ page }) => {
    if (mobile) await page.setViewportSize({ width: 390, height: 844 });
    const errors: string[] = [];
    page.on("pageerror", (e) => errors.push(e.message));
    await page.goto("/");
    expect(
      (await (await page.request.get("/api/v1/health")).json()).preview,
    ).toBe(process.env.NABTA_TEST_DB === "preview");
    await page.getByText("Welcome Back").waitFor();
    await page.evaluate(async () => {
      await document.fonts.ready;
      await Promise.all(Array.from(document.images, (i) => i.decode()));
    });
    await page.screenshot({ path: "test-results/login" + mobile + ".png" });
    const rect = await page.locator("form").boundingBox();
    expect(rect?.width).toBe(mobile ? 350 : 784);
    expect(rect?.height).toBe(mobile ? 424 : 486);
    await page.getByPlaceholder("Email").fill("preview@nabta.local");
    await page.getByPlaceholder("Password").fill(process.env.NABTA_ADMIN_PASSWORD ?? readFileSync("../admin.local", "utf8").trim());
    await page.getByRole("button", { name: "Log In" }).click();
    await expect(
      page.getByRole("heading", { name: "User administration" }),
    ).toBeVisible();
    await page.waitForTimeout(800);
    await page.screenshot({
      path: "test-results/home" + mobile + ".png",
      fullPage: true,
    });
    await expect(page.getByText("Inventory", { exact: true })).toHaveCount(0);
    await page
      .getByRole("button", { name: "Create account", exact: true })
      .click();
    await page.locator("select[name=role]").selectOption("CLIENT_COMPANY");
    await expect(page.locator("select[name=customer_id]")).toBeVisible();
    await page.keyboard.press("Escape");
    await page.getByLabel("Find a user").fill("omar");
    await expect(page.getByText("omar.farouk@wms-logistics.eg")).toBeVisible();
    await page.getByLabel("Profile", { exact: true }).click();
    await page.getByText("Sign out").click();
    await expect(page.getByText("Welcome Back")).toBeVisible();
    expect(errors).toEqual([]);
  });

import { readFileSync } from "node:fs";
const creds = JSON.parse(readFileSync("../accounts.local", "utf8"));
for (const [email, button] of [
  ["omar.farouk@wms-logistics.eg", "Create purchase order"],
  ["mona.kamel@wms-logistics.eg", "Create sales order"],
  ["tarek.hassan@wms-logistics.eg", "Prepare shipment"],
  ["executive@nabta.local", "Stock by product"],
  ["procurement@nileretail.eg", "Nile Retail Group"],
  ["supply@deltahospitals.eg", "Delta Medical Hospitals"],
]) {
  test("Workspace " + email, async ({ page }) => {
    await page.goto("/#audit_logs");
    await page.getByPlaceholder("Email").fill(email);
    await page.getByPlaceholder("Password").fill(creds[email].password);
    await page.getByRole("button", { name: "Log In" }).click();
    await expect(page.getByText(button).first()).toBeVisible();
    await expect(
      page.getByRole("button", { name: "Create account", exact: true }),
    ).toHaveCount(0);
    await page.screenshot({
      path: "test-results/" + email + ".png",
      fullPage: true,
    });
    if (
      creds[email].role.startsWith("OPERATIONS") ||
      creds[email].role.startsWith("LOGISTICS")
    ) {
      await page.getByText(button).first().click();
      await expect(page.getByRole("dialog")).toBeVisible();
    }
  });
}

