import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import UIAbility from '@ohos.app.ability.UIAbility';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import { AppContext } from '../utils/AppContext';
import { Logger } from '../utils/Logger';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    AppContext.setContext(this.context);
    Logger.info('xTerm EntryAbility onCreate');
  }

  onDestroy(): void {
    Logger.info('xTerm EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    AppContext.setContext(this.context);
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        Logger.error(`Failed to load content: ${JSON.stringify(err)}`);
        return;
      }
      Logger.info('xTerm Index page loaded successfully');
    });
  }

  onWindowStageDestroy(): void {
    Logger.info('xTerm EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    Logger.info('xTerm EntryAbility onForeground');
  }

  onBackground(): void {
    Logger.info('xTerm EntryAbility onBackground');
  }
}
