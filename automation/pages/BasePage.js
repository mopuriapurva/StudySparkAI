const { By, Key } = require('selenium-webdriver');
const config = require('../config/config');

class BasePage {
  constructor(driver) {
    this.driver = driver;
  }

  async open(relativePath = '') {
    const url = new URL(relativePath, config.baseUrl).toString();
    await this.driver.get(url);
    await this.waitForAppReady();
  }

  async waitForAppReady(timeout = config.timeoutMs) {
    await this.driver.wait(async () => {
      const count = await this.driver.executeScript(
        'return document.querySelectorAll("flt-semantics, [flt-semantics-identifier], input, button").length;',
      );
      return count > 0;
    }, timeout, 'Flutter Web semantics tree did not become ready in time');
  }

  async sleep(ms) {
    return new Promise((r) => setTimeout(r, ms));
  }

  async withRetry(fn, attempts = config.retries + 1) {
    let lastError;
    for (let i = 0; i < attempts; i++) {
      try {
        return await fn();
      } catch (err) {
        lastError = err;
        await this.sleep(300);
      }
    }
    throw lastError;
  }

  async findSemantic(id, label, timeout = 12000) {
    return this.driver.wait(async () => {
      const a = await this.driver.findElements(By.css(`[flt-semantics-identifier="${id}"]`));
      if (a.length > 0) return a[0];
      if (label) {
        const b = await this.driver.findElements(By.css(`[aria-label="${label}"], [aria-label*="${label}"]`));
        if (b.length > 0) return b[0];
      }
      return null;
    }, timeout, `Semantic element not found: ${id} (${label || ''})`);
  }

  async clickSemantic(id, label) {
    return this.withRetry(async () => {
      const el = await this.findSemantic(id, label);
      await this.driver.executeScript('arguments[0].scrollIntoView({block:"center"});', el);
      try {
        await el.click();
      } catch (_) {
        await this.driver.actions({ async: true }).move({ origin: el }).click().perform();
      }
      await this.sleep(200);
    });
  }

  async typeSemantic(id, label, text) {
    return this.withRetry(async () => {
      const container = await this.findSemantic(id, label);
      await this.driver.executeScript('arguments[0].scrollIntoView({block:"center"});', container);
      await this.driver.actions({ async: true }).move({ origin: container }).click().perform();
      await this.sleep(120);
      let active = await this.driver.switchTo().activeElement();
      const activeTag = (await active.getTagName()).toLowerCase();
      if (activeTag !== 'input' && activeTag !== 'textarea') {
        const enabledInputs = await this.driver.findElements(
          By.css('input:not([disabled]), textarea:not([disabled])'),
        );
        if (enabledInputs.length > 0) {
          active = enabledInputs[enabledInputs.length - 1];
        }
      }
      await active.sendKeys(Key.chord(Key.CONTROL, 'a'), Key.BACK_SPACE);
      if (text === '') {
        await active.sendKeys(' ', Key.BACK_SPACE);
      } else {
        await active.sendKeys(text);
      }
      await this.sleep(150);
    });
  }

  async clickButtonByText(text, timeout = 4000) {
    return this.withRetry(async () => {
      const el = await this.driver.wait(async () => {
        const els = await this.driver.findElements(
          By.xpath(`//*[(@role='button' or @role='tab' or @role='menuitem' or self::button or self::flt-semantics) and (contains(@aria-label, "${text}") or contains(normalize-space(.), "${text}"))]`),
        );
        return els.length > 0 ? els[0] : null;
      }, timeout, `Button not found: "${text}"`);
      await this.driver.executeScript('arguments[0].scrollIntoView({block:"center"});', el);
      try {
        await el.click();
      } catch (_) {
        await this.driver.actions({ async: true }).move({ origin: el }).click().perform();
      }
      await this.sleep(200);
    }, 2);
  }

  async hasText(text, timeout = 8000) {
    try {
      await this.driver.wait(async () => {
        return await this.driver.executeScript(`
          const needle = arguments[0].toLowerCase();
          if ((document.body.innerText || '').toLowerCase().includes(needle)) return true;
          for (const el of document.querySelectorAll('[aria-label]')) {
            if ((el.getAttribute('aria-label') || '').toLowerCase().includes(needle)) return true;
          }
          return false;
        `, text);
      }, timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  async getAccessibilityNodes() {
    return this.driver.executeScript(`
      return Array.from(document.querySelectorAll('[flt-semantics-identifier], [aria-label]')).map(el => ({
        id: el.getAttribute('flt-semantics-identifier') || '',
        label: el.getAttribute('aria-label') || '',
        role: el.getAttribute('role') || el.tagName.toLowerCase(),
      }));
    `);
  }

  async getPerformanceTiming() {
    return this.driver.executeScript(`
      const nav = performance.getEntriesByType('navigation')[0];
      if (!nav) return { loadMs: 0, domInteractiveMs: 0 };
      return {
        loadMs: Math.round(nav.loadEventEnd || nav.duration || 0),
        domInteractiveMs: Math.round(nav.domInteractive || 0),
      };
    `);
  }
}

module.exports = BasePage;
