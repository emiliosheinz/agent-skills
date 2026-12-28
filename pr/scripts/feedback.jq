# Turns the GraphQL response of feedback.sh into the PR's outstanding feedback.
#
# The caller prepends `def since: "<ISO time>";`. Only items whose latest activity is
# newer than `since` are kept; an empty string keeps everything.
#
# An item is outstanding when the last word on it is not one of this skill's replies:
# - a thread: unresolved, or resolved after a reply from this skill and spoken in again;
# - a top-level comment or review body: no reply from this skill names its id.
# A reply counts as this skill's only when the authenticated user wrote it and it carries
# the marker, so nobody else can hide a comment by pasting the marker into it.

.data.viewer.login as $me
| .data.repository.pullRequest as $pr
| def mine: .author.login == $me;
  def from_skill: mine and (.body | contains("<!-- pr-address"));
  def bot: .author.__typename == "Bot";
  # Anyone else human in the conversation makes it human; otherwise the user's own word
  # outranks a bot's.
  def category:
    if any(.[]; (bot or mine) | not) then "human"
    elif any(.[]; mine) then "self"
    else "automated" end;
  def comment: {author: (.author.login // "ghost"), bot: bot, mine: mine, url, at: .createdAt, body};
  [$pr.comments.nodes[] | select(from_skill) | .body | scan("<!-- pr-address:replied-to=([^ ]+) -->") | .[0]] as $replied
| {
    number: $pr.number,
    url: $pr.url,
    state: $pr.state,
    viewer: $me,
    cursor: ([
      $pr.reviewThreads.nodes[].comments.nodes[].createdAt,
      $pr.comments.nodes[].createdAt,
      ($pr.reviews.nodes[] | select(.state != "PENDING") | .createdAt)
    ] | max // ""),
    truncated: any($pr.reviewThreads, $pr.comments, $pr.reviews; .pageInfo.hasPreviousPage),
    items: [
      ($pr.reviewThreads.nodes[]
        | [.comments.nodes[] | select(from_skill | not)] as $asked
        | select(
            ($asked | length > 0)
            and (.comments.nodes[-1] | from_skill | not)
            and ((.isResolved | not) or any(.comments.nodes[]; from_skill))
          )
        | {
            kind: "thread",
            id,
            category: ($asked | category),
            at: $asked[-1].createdAt,
            path,
            line: (.line // .originalLine),
            outdated: .isOutdated,
            resolved: .isResolved,
            comments: [.comments.nodes[] | comment + {fromSkill: from_skill}]
          }),
      ($pr.comments.nodes[]
        | select((from_skill | not) and (.id | IN($replied[]) | not))
        | {kind: "comment", id, category: ([.] | category)} + comment),
      ($pr.reviews.nodes[]
        | select(.state != "PENDING" and .body != "" and (.id | IN($replied[]) | not))
        | {kind: "review", id, category: ([.] | category), state} + comment)
    ] | map(select(.at > since))
  }
