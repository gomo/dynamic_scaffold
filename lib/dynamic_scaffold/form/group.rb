# frozen_string_literal: true

module DynamicScaffold
  module Form
    # A presentation-only container; its items keep the original form scope.
    class Group
      attr_reader :items

      def initialize(legend, &item_builder)
        @legend = legend
        @legend_attributes = {}
        @item_builder = item_builder
        @items = []
      end

      def legend(*args)
        return @legend if args.empty?

        @legend_attributes = args.extract_options!
        @legend = args.first unless args.empty?
        self
      end

      def render_legend(view)
        attributes = @legend_attributes.symbolize_keys
        attributes[:class] = ['ds-legend', attributes[:class]].compact.join(' ')
        view.tag.legend(@legend, **attributes)
      end

      def item(type, *args, &block)
        item = @item_builder.call(type, *args, &block)
        @items << item
        item
      end
    end
  end
end
