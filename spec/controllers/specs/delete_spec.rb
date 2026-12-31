# frozen_string_literal: true

require 'rails_helper'
RSpec.describe SpecsController, type: :controller do
  delegate :dynamic_scaffold, to: :controller
  describe 'Delete' do
    it 'should be able to delete.' do
      controller.class.send(:dynamic_scaffold, Country) {}
      country = FactoryBot.create(:country)
      delete :destroy, params: { locale: :en, id: country.id }

      expect(Country.find_by(id: country.id)).to be_nil
      expect(response).to redirect_to specs_path
    end
    it 'should display error if you delete record that can not be deleted with foreign key constraints' do
      controller.class.send(:dynamic_scaffold, Country) {}
      state = FactoryBot.create(:state)
      delete :destroy, params: {
        locale: :en,
        id: state.country.id
      }

      expect(Country.find_by(id: state.country.id)).not_to be_nil
      expect(flash['dynamic_scaffold_danger']).not_to be_nil
      expect(response).to redirect_to specs_path
    end

    context 'when the record refuses to be destroyed after its associations are destroyed' do
      let(:shop) { FactoryBot.create(:shop) }

      before do
        stub_const('UndeletableShop', Class.new(Shop) do
          before_destroy do
            errors.add(:base, 'This shop is in use.')
            throw :abort
          end
        end)
        controller.class.send(:dynamic_scaffold, UndeletableShop) {}
        shop.shop_memos.create!(title: 'title', body: 'body')
      end

      it 'should keep the associations and display the error.' do
        delete :destroy, params: { locale: :en, id: shop.id }

        expect(Shop.find_by(id: shop.id)).not_to be_nil
        expect(shop.shop_memos.count).to eq 1
        expect(flash['dynamic_scaffold_danger']).to eq 'This shop is in use.'
        expect(response).to redirect_to specs_path
      end

      it 'should keep the associations inside an outer transaction.' do
        controller.define_singleton_method(:destroy) { Shop.transaction { super() } }
        delete :destroy, params: { locale: :en, id: shop.id }

        expect(shop.shop_memos.count).to eq 1
        expect(flash['dynamic_scaffold_danger']).to eq 'This shop is in use.'
      end

      it 'should roll back the changes made in the block.' do
        controller.define_singleton_method(:destroy) do
          super() {|record| record.update_columns(memo: 'changed in block') }
        end
        delete :destroy, params: { locale: :en, id: shop.id }

        expect(Shop.find(shop.id).memo).to be_nil
        expect(shop.shop_memos.count).to eq 1
        expect(flash['dynamic_scaffold_danger']).to eq 'This shop is in use.'
      end
    end

    it 'should destroy the record with the changes made in the block.' do
      controller.class.send(:dynamic_scaffold, Shop) {}
      shop = FactoryBot.create(:shop)
      state = FactoryBot.create(:state)
      shop.states << state
      controller.define_singleton_method(:destroy) do
        super() {|record| record.states.clear }
      end
      delete :destroy, params: { locale: :en, id: shop.id }

      expect(Shop.find_by(id: shop.id)).to be_nil
      expect(ShopState.count).to eq 0
      expect(flash['dynamic_scaffold_danger']).to be_nil
      expect(response).to redirect_to specs_path
    end
  end
end
