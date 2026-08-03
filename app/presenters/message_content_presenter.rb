class MessageContentPresenter < SimpleDelegator
  def outgoing_content
    rendered_content = Messages::MarkdownRendererService.new(
      content_with_survey_link,
      conversation.inbox.channel_type,
      conversation.inbox.channel
    ).render

    "#{whatsapp_agent_name_prefix}#{rendered_content}"
  end

  def webhook_content
    Messages::WebhookContentNormalizer.normalize(content_with_survey_link)
  end

  private

  # WhatsApp renders messages inside its own client, so the only way to show
  # who's replying is to put the agent's display name in the message body
  # itself, bold via WhatsApp's `*text*` markdown.
  def whatsapp_agent_name_prefix
    return '' unless conversation.inbox.channel_type == 'Channel::Whatsapp'
    return '' unless sender.is_a?(User)

    "*#{sender.available_name}*\n"
  end

  def content_with_survey_link
    if should_append_survey_link?
      survey_link = survey_url(conversation.uuid)
      custom_message = inbox.csat_config&.dig('message')
      custom_message.present? ? "#{custom_message} #{survey_link}" : I18n.t('conversations.survey.response', link: survey_link)
    else
      content
    end
  end

  def should_append_survey_link?
    input_csat? && !inbox.web_widget?
  end

  def survey_url(conversation_uuid)
    "#{ENV.fetch('FRONTEND_URL', nil)}/survey/responses/#{conversation_uuid}"
  end
end
