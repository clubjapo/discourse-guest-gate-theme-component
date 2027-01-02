import Component from "@glimmer/component";
import { fn } from "@ember/helper";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { modifier } from "ember-modifier";
import DButton from "discourse/components/d-button";
import getURL from "discourse/lib/get-url";
import { i18n } from "discourse-i18n";
import { currentPath, trackGuestGateEvent } from "../lib/guest-gate-analytics";

const REASON = "first_post";

export default class FirstPostGate extends Component {
  @service login;
  @service siteSettings;

  // Links to a reply (/t/topic/123/45) load the posts around it, not the first.
  ensureFirstPost = modifier((element, [topic]) => {
    const postStream = topic.postStream;
    if (!postStream.posts.some((post) => post.post_number === 1)) {
      postStream.refresh({ nearPost: 1, forceLoad: true });
    }
  });

  // Counts the gate once per topic, when it is actually on screen.
  trackShown = modifier((element, [topicId]) => {
    if (!topicId) {
      return;
    }

    const observer = new IntersectionObserver((entries) => {
      if (entries.some((entry) => entry.isIntersecting)) {
        observer.disconnect();
        trackGuestGateEvent("guest_gate_shown", {
          guest_gate_reason: REASON,
          guest_gate_path: currentPath(),
        });
      }
    });
    observer.observe(element);

    return () => observer.disconnect();
  });

  get topic() {
    return this.args.outletArgs.topic;
  }

  get replyCount() {
    return Math.max(0, (this.topic.posts_count || 1) - 1);
  }

  get title() {
    return this.replyCount > 0
      ? i18n(themePrefix("first_post_gate.title"), { count: this.replyCount })
      : i18n(themePrefix("first_post_gate.title_no_replies"));
  }

  get text() {
    return this.replyCount > 0
      ? i18n(themePrefix("first_post_gate.text"))
      : i18n(themePrefix("first_post_gate.text_no_replies"));
  }

  // Google first: it is the one most visitors already have open.
  get providers() {
    return [...this.login.externalLoginMethods]
      .sort((a, b) => Number(Boolean(b.isGoogle)) - Number(Boolean(a.isGoogle)))
      .map((method) => ({
        method,
        className: `btn-large first-post-gate__provider --${method.name}`,
        label: i18n(themePrefix("first_post_gate.continue_with"), {
          provider: method.prettyName,
        }),
      }));
  }

  get signupUrl() {
    return getURL(settings.custom_url_enabled ? settings.custom_signup_url : "/signup");
  }

  get loginUrl() {
    return getURL(settings.custom_url_enabled ? settings.custom_login_url : "/login");
  }

  get privacyUrl() {
    return this.siteSettings.privacy_policy_url || getURL("/privacy");
  }

  @action
  trackClick(clickAction) {
    trackGuestGateEvent("guest_gate_click", {
      guest_gate_click_action: clickAction,
      guest_gate_reason: REASON,
      guest_gate_path: currentPath(),
    });
  }

  @action
  externalLogin(method) {
    this.trackClick(`external_${method.name}`);
    this.login.externalLogin(method, { signup: true });
  }

  <template>
    <section
      class="first-post-gate"
      aria-labelledby="first-post-gate-title"
      {{this.ensureFirstPost this.topic}}
      {{this.trackShown this.topic.id}}
    >
      <h2 id="first-post-gate-title">{{this.title}}</h2>
      <p>{{this.text}}</p>

      <div class="first-post-gate__actions">
        {{#each this.providers as |provider|}}
          <DButton
            class={{provider.className}}
            @translatedLabel={{provider.label}}
            @action={{fn this.externalLogin provider.method}}
          />
        {{/each}}
        <a
          class="btn btn-default btn-large"
          href={{this.signupUrl}}
          {{on "click" (fn this.trackClick "signup")}}
        >{{i18n (themePrefix "first_post_gate.email")}}</a>
      </div>

      <p class="first-post-gate__links">
        <a
          href={{this.loginUrl}}
          {{on "click" (fn this.trackClick "login")}}
        >{{i18n (themePrefix "first_post_gate.log_in")}}</a>
        <a href={{this.privacyUrl}}>{{i18n
            (themePrefix "first_post_gate.privacy")
          }}</a>
      </p>
    </section>
  </template>
}
