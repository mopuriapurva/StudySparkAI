const { By, until, Key } = require('selenium-webdriver');

class BasePage {
  constructor(driver) {
    this.driver = driver;
  }

  async open(url) {
    await this.driver.get(url);
    await this.waitForFlutterSemantics();
  }

  async waitForFlutterSemantics(timeout = 25000) {
    await this.driver.wait(async () => {
      const count = await this.driver.executeScript(
        'return document.querySelectorAll("flt-semantics, [flt-semantics-identifier], input, button").length;',
      );
      return count > 0;
    }, timeout, 'Flutter Web accessibility semantics tree did not render in time');
  }

  async retry(fn, attempts = 3, delayMs = 350) {
    let lastErr;
    for (let i = 0; i < attempts; i++) {
      try {
        return await fn();
      } catch (err) {
        lastErr = err;
        await this.sleep(delayMs);
      }
    }
    throw lastErr;
  }

  async sleep(ms) {
    return new Promise((r) => setTimeout(r, ms));
  }

  byIdentifier(id) {
    return By.css(`[flt-semantics-identifier="${id}"]`);
  }

  byAriaLabel(label) {
    return By.css(`[aria-label="${label}"], [aria-label*="${label}"]`);
  }

  async findByIdentifierOrLabel(id, label, timeout = 12000) {
    return this.driver.wait(async () => {
      const byId = await this.driver.findElements(this.byIdentifier(id));
      if (byId.length > 0) return byId[0];
      if (label) {
        const byLbl = await this.driver.findElements(this.byAriaLabel(label));
        if (byLbl.length > 0) return byLbl[0];
      }
      return null;
    }, timeout, `Element not found: id="${id}" label="${label || ''}"`);
  }

  async clickSemantic(id, label) {
    return this.retry(async () => {
      const el = await this.findByIdentifierOrLabel(id, label);
      await this.driver.executeScript('arguments[0].scrollIntoView({block:"center"});', el);
      try {
        await el.click();
      } catch (_) {
        await this.driver.actions({ async: true }).move({ origin: el }).click().perform();
      }
      await this.sleep(250);
    });
  }

  async typeIntoSemantic(id, label, text, clearFirst = true) {
    return this.retry(async () => {
      const container = await this.findByIdentifierOrLabel(id, label);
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
      if (clearFirst) {
        await active.sendKeys(Key.chord(Key.CONTROL, 'a'), Key.BACK_SPACE);
        if (text === '') {
          // Ensure Flutter Web TextField.onChanged fires when clearing to empty string
          await active.sendKeys(' ', Key.BACK_SPACE);
        }
      }
      if (text !== '') {
        await active.sendKeys(text);
      }
      await this.sleep(150);
    });
  }

  async clickButtonByText(text, timeout = 4000) {
    return this.retry(async () => {
      const el = await this.driver.wait(async () => {
        const matches = await this.driver.findElements(
          By.xpath(`//*[(@role='button' or @role='tab' or @role='menuitem' or self::button or self::flt-semantics) and (contains(@aria-label, "${text}") or contains(normalize-space(.), "${text}"))]`),
        );
        return matches.length > 0 ? matches[0] : null;
      }, timeout, `Button with text "${text}" not found`);
      await this.driver.executeScript('arguments[0].scrollIntoView({block:"center"});', el);
      try {
        await el.click();
      } catch (_) {
        await this.driver.actions({ async: true }).move({ origin: el }).click().perform();
      }
      await this.sleep(200);
    }, 2, 200);
  }

  async hasText(text, timeout = 8000) {
    try {
      await this.driver.wait(async () => {
        return await this.driver.executeScript(`
          const t = arguments[0].toLowerCase();
          const bodyText = (document.body.innerText || '').toLowerCase();
          if (bodyText.includes(t)) return true;
          const els = document.querySelectorAll('[aria-label]');
          for (const e of els) {
            if ((e.getAttribute('aria-label') || '').toLowerCase().includes(t)) return true;
          }
          return false;
        `, text);
      }, timeout);
      return true;
    } catch (_) {
      return false;
    }
  }

  async getBodyAccessibilitySnapshot() {
    return this.driver.executeScript(`
      const nodes = Array.from(document.querySelectorAll('[flt-semantics-identifier], [aria-label]'));
      return nodes.map(n => ({
        id: n.getAttribute('flt-semantics-identifier') || '',
        label: n.getAttribute('aria-label') || '',
        role: n.getAttribute('role') || n.tagName.toLowerCase(),
      }));
    `);
  }
}

module.exports = BasePage;
