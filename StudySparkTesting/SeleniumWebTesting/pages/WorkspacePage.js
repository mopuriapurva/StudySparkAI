const BasePage = require('./BasePage');

class WorkspacePage extends BasePage {
  async navigateTo(navId, label) {
    await this.clickSemantic(navId, label);
    await this.sleep(450);
  }

  async logout() {
    await this.navigateTo('nav_profile', 'Profile & Settings');
    await this.clickSemantic('logout_btn', 'Logout');
    await this.findByIdentifierOrLabel('auth_email_field', 'Email Address', 12000);
  }
}

module.exports = WorkspacePage;
