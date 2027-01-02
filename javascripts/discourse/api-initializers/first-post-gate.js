import { apiInitializer } from "discourse/lib/api";
import FirstPostGate from "../components/first-post-gate";
import { matchesGateVisibility } from "../lib/guest-gate-visibility";

// Guests read the first post; the sign-up box takes the place of the replies.
// Crawlers are not affected: Discourse serves them its own HTML view.
export default apiInitializer((api) => {
  if (api.getCurrentUser() || settings.gate_style !== "first_post") {
    return;
  }

  const isGated = (topic) => Boolean(topic?.url) && matchesGateVisibility(topic.url);

  api.modifyClass(
    "component:post-stream",
    (Superclass) =>
      class extends Superclass {
        get posts() {
          const posts = super.posts;
          return isGated(this.args.topic)
            ? posts.filter((post) => post.post_number === 1)
            : posts;
        }
      }
  );

  // Without this the short page would keep loading replies nobody can see.
  api.modifyClass(
    "model:post-stream",
    (Superclass) =>
      class extends Superclass {
        get canAppendMore() {
          return !isGated(this.topic) && super.canAppendMore;
        }

        get canPrependMore() {
          return !isGated(this.topic) && super.canPrependMore;
        }
      }
  );

  api.renderInOutlet(
    "post-stream-bottom",
    class extends FirstPostGate {
      static shouldRender(args) {
        return isGated(args.topic);
      }
    }
  );
});
