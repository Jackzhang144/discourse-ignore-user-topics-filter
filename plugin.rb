# frozen_string_literal: true

# discourse-ignore-user-topics-filter
# https://github.com/jackzhang144/discourse-ignore-user-topics-filter

name "discourse-ignore-user-topics-filter"
version "0.0.1"

authors "Jack Zhang"
description "Filter out topics created by ignored users from the homepage"

enabled_site_setting :ignore_user_topics_filter_enabled

after_initialize do
  # Filter out topics where the original poster (first post) is an ignored user
  TopicQuery.results_filter_callbacks << ->(_type, result, user, _options) do
    next result unless user
    next result unless SiteSetting.ignore_user_topics_filter_enabled

    # Get IDs of users ignored by the current user, excluding staff members
    ignored_user_ids =
      IgnoredUser
        .where(user: user)
        .joins(:ignored_user)
        .where("users.admin = FALSE AND users.moderator = FALSE")
        .pluck(:ignored_user_id)

    next result unless ignored_user_ids.any?

    # Exclude topics where the first post was created by an ignored user
    result.where(
      "topics.id NOT IN (
        SELECT topic_id FROM posts
        WHERE posts.user_id IN (:ignored_user_ids)
          AND posts.post_number = 1
      )",
      ignored_user_ids: ignored_user_ids,
    )
  end
end
